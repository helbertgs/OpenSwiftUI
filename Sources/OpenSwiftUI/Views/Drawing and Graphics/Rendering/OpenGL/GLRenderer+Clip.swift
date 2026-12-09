//
// GLRenderer+Clip.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension GLRenderer {

    /// Draws `sub` inside a clip.
    ///
    /// A rectangle whose edges fall on whole pixels, under any transform that keeps it axis-aligned, becomes a scissor.
    /// Everything else, including `.inverse`, is written into the stencil buffer. The stencil is cleaned up when `sub` is done.
    func drawClipped(_ sub: DisplayList, path: Path, evenOdd: Bool, inverse: Bool, _ state: State) throws(RenderingError) {
        let polylines = PathFlattener.Cache.shared.flatten(path, transform: state.transform)
        if !inverse, let rect = Software.Renderer.Engine.alignedRect(of: polylines) {
            var next = state
            guard let common = state.clip.region.intersection(rect) else { return }
            next.clip.region = common
            try draw(sub, next)
            return
        }
        let entry = GLClip.Stencil(polylines: polylines, evenOdd: evenOdd, inverse: inverse)
        let level = state.clip.stencilClips.count
        writeClip(entry, level: level, parents: state.clip)
        var next = state
        next.clip.stencilClips.append(entry)
        do throws(RenderingError) {
            try draw(sub, next)
        } catch {
            batch.flush()
            throw error
        }
        batch.flush()
        removeClip(level: level, parents: state.clip)
    }

    /// Writes the clip at stack position `level` into the stencil buffer, where the clips below it (`parents`) allow.
    ///
    /// Levels 0 and 1 own bits `0x80` and `0x40`. From level 2 on, bit `0x40` is narrowed: it is cleared outside the new clip.
    func writeClip(_ clip: GLClip.Stencil, level: Int, parents: GLClip) {
        let parentMask = parents.mask
        let region = parents.region
        guard let program = try? shaders.program(for: .color) else { return }
        let fan = GLRendererGeometry.triangleFan(clip.polylines)
        let bounds = GLRendererGeometry.bounds(of: clip.polylines).flatMap { coverRegion(of: $0, within: region) }
        let full = Rect3D(x: Double(region.minX), y: Double(region.minY), width: Double(region.width), height: Double(region.height))

        // Pass 1: winding of the new clip, only where the parent clips allow.
        if !fan.isEmpty {
            var count = GLStencilState()
            count.isEnabled = true
            count.compare = .equal
            count.reference = parentMask
            count.compareMask = parentMask
            count.writeMask = GLStencilBits.winding
            if clip.evenOdd {
                count.front = GLStencilOperations(pass: .invert)
                count.back = GLStencilOperations(pass: .invert)
            } else {
                count.front = GLStencilOperations(pass: .incrementWrap)
                count.back = GLStencilOperations(pass: .decrementWrap)
            }
            submit(fan, program: program, uniforms: ShaderUniforms(), blend: nil, stencil: count, scissor: region, colorWrite: false)
        }

        func cover(_ rect: Rect3D, _ state: GLStencilState) {
            submit(GLRendererGeometry.quad(rect), program: program, uniforms: ShaderUniforms(), blend: nil, stencil: state, scissor: region, colorWrite: false)
        }
        func test(_ compare: GLStencilCompare, reference: Int, mask: Int, write: Int, pass: GLStencilOperation) -> GLStencilState {
            var s = GLStencilState()
            s.isEnabled = true
            s.compare = compare
            s.reference = reference
            s.compareMask = mask
            s.writeMask = write
            s.front = GLStencilOperations(pass: pass)
            s.back = GLStencilOperations(pass: pass)
            return s
        }

        if level < 2 {
            let bit = level == 0 ? GLStencilBits.firstClip : GLStencilBits.secondClip
            let value = parentMask | bit
            if !clip.inverse {
                // Inside: winding is not zero. REPLACE also clears the winding bits.
                if let bounds { cover(bounds, test(.notEqual, reference: 0, mask: GLStencilBits.winding, write: 0xFF, pass: .replace).with(reference: value)) }
            } else {
                // Outside: the parents are set and the winding is zero.
                cover(full, test(.equal, reference: parentMask, mask: parentMask | GLStencilBits.winding, write: 0xFF, pass: .replace).with(reference: value))
                if let bounds { cover(bounds, test(.notEqual, reference: 0, mask: GLStencilBits.winding, write: GLStencilBits.winding, pass: .zero)) }
            }
        } else {
            // Narrow bit 0x40 and keep it only where the new clip holds.
            let both = GLStencilBits.firstClip | GLStencilBits.secondClip
            if !clip.inverse {
                cover(full, test(.equal, reference: both, mask: both | GLStencilBits.winding, write: GLStencilBits.secondClip, pass: .zero))
            } else if let bounds {
                cover(bounds, test(.less, reference: both, mask: both | GLStencilBits.winding, write: GLStencilBits.secondClip, pass: .zero))
            }
            if let bounds { cover(bounds, test(.notEqual, reference: 0, mask: GLStencilBits.winding, write: GLStencilBits.winding, pass: .zero)) }
        }
    }

    /// Takes the clip at `level` back out of the stencil buffer, over the region it was written in.
    ///
    /// Levels 0 and 1 clear their bit. A deeper level shared bit `0x40` with the levels below it, so that bit is cleared
    /// and the stack from level 1 up to the clip below is replayed.
    func removeClip(level: Int, parents: GLClip) {
        guard let program = try? shaders.program(for: .color) else { return }
        let region = parents.region
        let full = Rect3D(x: Double(region.minX), y: Double(region.minY), width: Double(region.width), height: Double(region.height))
        let bit = level == 0 ? GLStencilBits.firstClip : GLStencilBits.secondClip
        var clear = GLStencilState()
        clear.isEnabled = true
        clear.compare = .always
        clear.writeMask = bit
        clear.front = GLStencilOperations(pass: .zero)
        clear.back = GLStencilOperations(pass: .zero)
        submit(GLRendererGeometry.quad(full), program: program, uniforms: ShaderUniforms(), blend: nil, stencil: clear, scissor: region, colorWrite: false)
        guard level >= 2 else { return }
        var replay = parents
        replay.stencilClips = Array(parents.stencilClips.prefix(1))
        for index in 1..<level {
            writeClip(parents.stencilClips[index], level: index, parents: replay)
            replay.stencilClips.append(parents.stencilClips[index])
        }
    }
}

extension GLStencilState {

    /// The same state with another reference value.
    fileprivate func with(reference value: Int) -> GLStencilState {
        var copy = self
        copy.reference = value
        return copy
    }
}
