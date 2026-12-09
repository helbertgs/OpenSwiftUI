//
// GLRenderer+Layers.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension GLRenderer {

    // MARK: Layers

    /// Draws something into a pooled framebuffer that covers `area` (device pixels) and returns it, resolved to a texture.
    ///
    /// The caller gives the layer back with `targets.release(_:)` when it has composited it.
    func renderLayer(area: Pixel.Region, state: State, draw body: (State) throws(RenderingError) -> Void) throws(RenderingError) -> GLColorTarget {
        let side = min(DisplayListTraversal.maximumGroupSide, device.maxTextureSize)
        guard area.width <= side, area.height <= side else {
            throw .surfaceTooLarge(width: area.width, height: area.height)
        }
        let layer = try targets.acquire(width: area.width, height: area.height, samples: sampleCount)
        let outer = frame
        batch.flush()
        beginFrame(Frame(target: layer, originX: area.minX, originY: area.minY))
        layer.clear()
        var inner = state
        inner.clip = GLClip(region: area)
        inner.opacity = 1
        inner.blendMode = .normal
        do throws(RenderingError) {
            try body(inner)
        } catch {
            batch.discardPendingVertices()
            beginFrame(outer)
            targets.release(layer)
            throw error
        }
        batch.flush()
        layer.resolve(to: .texture)
        beginFrame(outer)
        return layer
    }

    /// Renders `list` into a layer that covers its device bounds widened by `margin`, cut to the frame (and to the clip when `margin` is 0).
    func renderLayer(_ list: DisplayList, state: State, margin: Double) throws(RenderingError) -> (GLColorTarget, Pixel.Region)? {
        guard let bounds = DisplayListTraversal.deviceBounds(of: list, transform: state.transform, margin: margin) else { return nil }
        let wanted = Pixel.Region(
            minX: Int(max(-1e9, bounds.minX.rounded(.down))), minY: Int(max(-1e9, bounds.minY.rounded(.down))),
            maxX: Int(min(1e9, bounds.maxX.rounded(.up))), maxY: Int(min(1e9, bounds.maxY.rounded(.up)))
        )
        guard var area = wanted.intersection(frame.region) else { return nil }
        if margin == 0 {
            guard let visible = area.intersection(state.clip.region) else { return nil }
            area = visible
        }
        let layer = try renderLayer(area: area, state: state) { s throws(RenderingError) in try self.draw(list, s) }
        return (layer, area)
    }

    /// Draws `list` as one layer, then composites it with `opacity` and `blendMode`.
    func drawGroup(_ list: DisplayList, state: State, opacity: Double, blendMode: GraphicsContext.BlendMode) throws(RenderingError) {
        guard let (layer, area) = try renderLayer(list, state: state, margin: 0) else { return }
        defer { targets.release(layer) }
        try composite(layer, at: area, clip: state.clip, opacity: opacity, blendMode: blendMode)
    }

    /// Draws content into a layer sized to the clip, then composites the layer with `opacity` and the state's blend mode.
    func drawLayered(opacity: Double, _ state: State, _ body: (State) throws(RenderingError) -> Void) throws(RenderingError) {
        let area = state.clip.region
        guard area.width > 0, area.height > 0 else { return }
        let layer = try renderLayer(area: area, state: state, draw: body)
        defer { targets.release(layer) }
        try composite(layer, at: area, clip: state.clip, opacity: opacity, blendMode: state.blendMode)
    }

    /// Content whose blend mode needs the destination in a shader: it renders to a layer, then `Internal/Blend` combines the layer
    /// with the pixels already there.
    func drawBlended(_ value: DisplayList.Content.Value, frame itemFrame: Rect3D, _ state: State) throws(RenderingError) {
        var area = state.clip.region
        switch value {
        case .color, .image, .shape(_, _, .fill):
            let bounds = state.transform.apply(to: itemFrame)
            if !itemFrame.isNull, bounds.minX.isFinite, bounds.maxX.isFinite, bounds.minY.isFinite, bounds.maxY.isFinite {
                let box = Pixel.Region(minX: Int(bounds.minX.rounded(.down)) - 2, minY: Int(bounds.minY.rounded(.down)) - 2,
                                       maxX: Int(bounds.maxX.rounded(.up)) + 2, maxY: Int(bounds.maxY.rounded(.up)) + 2)
                guard let cut = area.intersection(box) else { return }
                area = cut
            }
        default:
            break
        }
        guard area.width > 0, area.height > 0 else { return }
        let layer = try renderLayer(area: area, state: state) { s throws(RenderingError) in
            try self.drawPlainContent(value, frame: itemFrame, s)
        }
        defer { targets.release(layer) }
        try composite(layer, at: area, clip: state.clip, opacity: state.opacity, blendMode: state.blendMode)
    }

    // MARK: Compositing

    /// Draws a layer's pixels onto the current frame, inside `clip`.
    func composite(_ layer: GLColorTarget, at area: Pixel.Region, clip: GLClip, opacity: Double, blendMode: GraphicsContext.BlendMode) throws(RenderingError) {
        guard let visible = area.intersection(clip.region), let texture = layer.resolvedTexture else { return }
        switch GLBlendMode.mapping(for: blendMode) {
        case .state(let blend):
            let program = try shaders.program(for: .image)
            var uniforms = ShaderUniforms()
            uniforms.set("uImage", .sampler(0))
            uniforms.set("uStraightAlpha", .int(0))
            uniforms.set("uTint", .vec4(0, 0, 0, 0))
            uniforms.set("uIsTemplate", .int(0))
            uniforms.set("uOpacity", .float(opacity))
            uniforms.set("uEncodedGray", .int(0))
            submit(layerQuad(visible, in: area), program: program, uniforms: uniforms, texture: texture,
                   blend: blend, stencil: clipTest(clip), scissor: visible)
        case .requiresBlendProgram:
            try compositeWithBlendProgram(layer, texture: texture, at: area, visible: visible, clip: clip, opacity: opacity, mode: blendMode)
        }
    }

    /// A quad for `visible` that samples a layer texture covering `area`. Texture row 0 is the bottom of the layer.
    func layerQuad(_ visible: Pixel.Region, in area: Pixel.Region) -> [Float] {
        let w = Double(area.width), h = Double(area.height)
        let u0 = Double(visible.minX - area.minX) / w, u1 = Double(visible.maxX - area.minX) / w
        let v0 = 1 - Double(visible.minY - area.minY) / h, v1 = 1 - Double(visible.maxY - area.minY) / h
        let rect = Rect3D(x: Double(visible.minX), y: Double(visible.minY), width: Double(visible.width), height: Double(visible.height))
        return GLRendererGeometry.quad(rect, uv: (u0, v0, u1, v1))
    }

    /// The `texelFetch` offset of a texture that covers `area`, for fragments of the current frame (bottom-left coordinates).
    func textureOffset(of area: Pixel.Region) -> (x: Int, y: Int) {
        let f = frame
        return (f.originX - area.minX, area.maxY - (f.originY + f.target.height))
    }

    /// `Internal/Blend`: the layer is the source and the pixels already in the frame are the destination.
    private func compositeWithBlendProgram(
        _ layer: GLColorTarget, texture: GLTexture, at area: Pixel.Region, visible: Pixel.Region, clip: GLClip, opacity: Double, mode: GraphicsContext.BlendMode
    ) throws(RenderingError) {
        batch.flush()
        let target = frame.target
        // Copy the destination into the target's own texture, so the shader can read it while the frame is drawn into.
        target.resolve(to: .texture, region: glRegion(visible))
        guard let destination = target.resolvedTexture else { return }
        let program = try shaders.program(for: .blend)
        let source = textureOffset(of: area)
        var uniforms = ShaderUniforms()
        uniforms.set("uSource", .sampler(0))
        uniforms.set("uDestination", .sampler(1))
        uniforms.set("uMode", .int(mode.rawValue))
        uniforms.set("uOpacity", .float(opacity))
        uniforms.set("uSourceOffset", .ivec2(source.x, source.y))
        uniforms.set("uDestinationOffset", .ivec2(0, 0))
        submit(layerQuad(visible, in: area), program: program, uniforms: uniforms, texture: texture,
               extraTextures: [(1, destination)], blend: nil, stencil: clipTest(clip), scissor: visible)
    }

    // MARK: Masks

    /// Draws `sub` through the alpha of `mask`: both render into layers, and `Internal/Composite` multiplies them.
    func drawMasked(_ sub: DisplayList, mask: DisplayList, inverse: Bool, _ state: State) throws(RenderingError) {
        guard let (content, area) = try renderLayer(sub, state: state, margin: 0) else { return }
        defer { targets.release(content) }
        let coverage: GLColorTarget
        do throws(RenderingError) {
            coverage = try renderLayer(area: area, state: state) { s throws(RenderingError) in try self.draw(mask, s) }
        } catch {
            throw error
        }
        defer { targets.release(coverage) }
        guard let visible = area.intersection(state.clip.region), let sourceTexture = content.resolvedTexture, let maskTexture = coverage.resolvedTexture else { return }
        let program = try shaders.program(for: .composite)
        let offset = textureOffset(of: area)
        var uniforms = ShaderUniforms()
        uniforms.set("uSource", .sampler(0))
        uniforms.set("uMask", .sampler(1))
        uniforms.set("uOpacity", .float(state.opacity))
        uniforms.set("uInvertMask", .int(inverse ? 1 : 0))
        uniforms.set("uOffset", .ivec2(offset.x, offset.y))
        let blend: GLBlendState
        if case .state(let mapped) = GLBlendMode.mapping(for: state.blendMode) { blend = mapped } else { blend = .normal }
        submit(layerQuad(visible, in: area), program: program, uniforms: uniforms, texture: sourceTexture,
               extraTextures: [(1, maskTexture)], blend: blend, stencil: clipTest(state.clip), scissor: visible)
    }
}
