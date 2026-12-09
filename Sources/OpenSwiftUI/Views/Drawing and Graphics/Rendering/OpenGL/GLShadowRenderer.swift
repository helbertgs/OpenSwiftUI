//
// GLShadowRenderer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// The numbers the GL blur and shadow share with the software backend, and the blur itself.
///
/// The blur is a two-pass separable Gaussian run by `Internal/Blur`. σ follows the same rule as software
/// (`Software.Filters.sigma`: half the radius, times the transform's scale), and the kernel reaches `ceil(3σ)` pixels.
enum GLShadowRenderer {

    /// The Gaussian σ in device pixels.
    static func sigma(radius: Double, transform: AffineTransform3D) -> Double {
        Software.Filters.sigma(radius: radius, transform: transform)
    }

    /// The kernel half-width in pixels.
    static func kernelRadius(sigma: Double) -> Int {
        Int((3 * sigma).rounded(.up))
    }

    /// The shadow's offset in whole device pixels, as software rounds it.
    static func offset(x: Double, y: Double, transform: AffineTransform3D) -> (dx: Int, dy: Int) {
        let origin = transform.apply(to: Point3D(x: 0, y: 0))
        let moved = transform.apply(to: Point3D(x: x, y: y))
        return (Int((moved.x - origin.x).rounded()), Int((moved.y - origin.y).rounded()))
    }
}

extension GLRenderer {

    /// Draws a filtered sublist: `blur` and `shadow` are rendered, every other filter is reported as unsupported.
    func drawFiltered(_ list: DisplayList, filter: GraphicsContext.Filter, _ state: State) throws(RenderingError) {
        switch filter.kind {
        case .blur(let radius, _):
            let sigma = GLShadowRenderer.sigma(radius: radius, transform: state.transform)
            guard sigma > 0 else {
                try draw(list, state)
                return
            }
            var inner = state
            inner.opacity = 1
            inner.blendMode = .normal
            guard let (layer, area) = try renderLayer(list, state: inner, margin: Software.Filters.expansion(of: filter, transform: state.transform)) else { return }
            defer { targets.release(layer) }
            let blurred = try blur(layer, sigma: sigma, channels: 4)
            defer { targets.release(blurred) }
            try composite(blurred, at: area, clip: state.clip, opacity: state.opacity, blendMode: state.blendMode)
        case .shadow(let color, let radius, let x, let y, let blendMode, let options):
            try drawShadow(list, color: color, radius: radius, x: x, y: y, blendMode: blendMode, options: options, filter: filter, state)
        default:
            throw .unsupported("filter \(filter.kind)")
        }
    }

    /// Blurs a layer with two passes of `Internal/Blur`. `channels` is 4 for color, or 1 to blur alpha and write it to every channel.
    func blur(_ source: GLColorTarget, sigma: Double, channels: Int) throws(RenderingError) -> GLColorTarget {
        let width = source.width, height = source.height
        let horizontal = try targets.acquire(width: width, height: height, samples: 0)
        defer { targets.release(horizontal) }
        let result = try targets.acquire(width: width, height: height, samples: 0)
        do throws(RenderingError) {
            try blurPass(from: source, into: horizontal, direction: (1, 0), sigma: sigma, channels: channels)
            try blurPass(from: horizontal, into: result, direction: (0, 1), sigma: sigma, channels: channels)
        } catch {
            targets.release(result)
            throw error
        }
        return result
    }

    private func blurPass(from source: GLColorTarget, into destination: GLColorTarget, direction: (Int, Int), sigma: Double, channels: Int) throws(RenderingError) {
        guard let texture = source.resolvedTexture else { return }
        let outer = frame
        batch.flush()
        beginFrame(Frame(target: destination, originX: 0, originY: 0))
        destination.clear()
        let program = try shaders.program(for: .blur)
        var uniforms = ShaderUniforms()
        uniforms.set("uSource", .sampler(0))
        uniforms.set("uDirection", .ivec2(direction.0, direction.1))
        // A sigma of 0 copies the pixels: a kernel of one tap.
        uniforms.set("uSigma", .float(sigma > 0 ? sigma : 1))
        uniforms.set("uRadius", .int(sigma > 0 ? GLShadowRenderer.kernelRadius(sigma: sigma) : 0))
        uniforms.set("uChannels", .int(channels))
        let region = Pixel.Region(minX: 0, minY: 0, maxX: destination.width, maxY: destination.height)
        let rect = Rect3D(x: 0, y: 0, width: Double(destination.width), height: Double(destination.height))
        submit(GLRendererGeometry.quad(rect), program: program, uniforms: uniforms, texture: texture, blend: nil, stencil: .disabled, scissor: region)
        destination.resolve(to: .texture)
        beginFrame(outer)
    }

    /// Draws the children's blurred, tinted, offset alpha and the children themselves.
    private func drawShadow(
        _ list: DisplayList, color: Color, radius: Double, x: Double, y: Double, blendMode: GraphicsContext.BlendMode,
        options: GraphicsContext.ShadowOptions, filter: GraphicsContext.Filter, _ state: State
    ) throws(RenderingError) {
        if options.contains(.disablesGroup) || options.contains(.invertsAlpha) {
            throw .unsupported("shadow options \(options)")
        }
        var inner = state
        inner.opacity = 1
        inner.blendMode = .normal
        let margin = Software.Filters.expansion(of: filter, transform: state.transform)
        guard let (content, area) = try renderLayer(list, state: inner, margin: margin) else { return }
        defer { targets.release(content) }

        let sigma = GLShadowRenderer.sigma(radius: radius, transform: state.transform)
        let (dx, dy) = GLShadowRenderer.offset(x: x, y: y, transform: state.transform)
        let shadowAlpha = try blur(content, sigma: max(sigma, 0), channels: 1)
        defer { targets.release(shadowAlpha) }

        let resolvedColor = color.resolve(in: EnvironmentValues())
        func drawShadowLayer() throws(RenderingError) {
            guard let texture = shadowAlpha.resolvedTexture, let visible = area.intersection(state.clip.region) else { return }
            let program = try shaders.program(for: .text)
            let a = resolvedColor.opacity * state.opacity
            var uniforms = ShaderUniforms()
            uniforms.set("uAtlas", .sampler(0))
            uniforms.set("uColor", .vec4(resolvedColor.linearRed * a, resolvedColor.linearGreen * a, resolvedColor.linearBlue * a, a))
            // The shadow is the alpha layer moved by (dx, dy), so the quad moves and the texture does not.
            let moved = Pixel.Region(minX: area.minX + dx, minY: area.minY + dy, maxX: area.maxX + dx, maxY: area.maxY + dy)
            guard let shown = moved.intersection(state.clip.region) else { return }
            _ = visible
            let u0 = Double(shown.minX - moved.minX) / Double(area.width), u1 = Double(shown.maxX - moved.minX) / Double(area.width)
            let v0 = 1 - Double(shown.minY - moved.minY) / Double(area.height), v1 = 1 - Double(shown.maxY - moved.minY) / Double(area.height)
            let rect = Rect3D(x: Double(shown.minX), y: Double(shown.minY), width: Double(shown.width), height: Double(shown.height))
            let blend = try fixedFunctionBlend(blendMode)
            submit(GLRendererGeometry.quad(rect, uv: (u0, v0, u1, v1)), program: program, uniforms: uniforms, texture: texture,
                   blend: blend, stencil: clipTest(state.clip), scissor: shown)
        }

        if options.contains(.shadowOnly) {
            try drawShadowLayer()
        } else if options.contains(.shadowAbove) {
            try composite(content, at: area, clip: state.clip, opacity: state.opacity, blendMode: state.blendMode)
            try drawShadowLayer()
        } else {
            try drawShadowLayer()
            try composite(content, at: area, clip: state.clip, opacity: state.opacity, blendMode: state.blendMode)
        }
    }
}
