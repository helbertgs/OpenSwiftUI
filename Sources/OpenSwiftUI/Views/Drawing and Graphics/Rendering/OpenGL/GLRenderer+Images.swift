//
// GLRenderer+Images.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension GLRenderer {

    /// Draws a bitmap into its destination rectangle, under the current transform.
    ///
    /// The `Internal/Image` program samples the texture: `GL_NEAREST` for `.none` interpolation and `GL_LINEAR` otherwise.
    /// A nine-slice image is drawn as up to nine quads, and a tiled one as one quad with repeating coordinates.
    /// A template image uses only the alpha of the texture and fills it with the tint (a solid color).
    func drawImage(_ image: GraphicsImage, _ drawing: ImageDrawing, _ state: State) throws(RenderingError) {
        guard !image.isEmpty, !drawing.destination.isNull, drawing.destination.size.width > 0, drawing.destination.size.height > 0,
              state.transform.inverted() != nil else { return }
        var tint = SIMD4<Double>.zero
        if drawing.isTemplate, let shading = drawing.tint {
            guard let paint = try paint(for: shading, opacity: 1, transform: state.transform) else { return }
            guard case .vec4(let r, let g, let b, let a)? = paint.uniforms["uColor"] else {
                throw .unsupported("a template image tinted with something other than a color")
            }
            tint = SIMD4(r, g, b, a)
        }
        let (texture, prepared) = try textures.texture(for: image)
        let isTiled = drawing.resizingMode == .tile
        texture.setSampling(filter: drawing.interpolation == .none ? .nearest : .linear, wrap: isTiled ? .repeat : .clamp)

        let vertices = imageVertices(for: image, drawing, transform: state.transform)
        let blend = try fixedFunctionBlend(state.blendMode)
        let program = try shaders.program(for: .image)
        var uniforms = ShaderUniforms()
        uniforms.set("uImage", .sampler(0))
        uniforms.set("uStraightAlpha", .int(prepared.isStraightAlpha ? 1 : 0))
        uniforms.set("uTint", .vec4(tint.x, tint.y, tint.z, tint.w))
        uniforms.set("uIsTemplate", .int(drawing.isTemplate ? 1 : 0))
        uniforms.set("uOpacity", .float(state.opacity))
        uniforms.set("uEncodedGray", .int(prepared.isEncodedGray ? 1 : 0))

        // The image is drawn as a path of its destination: the clip bits and the scissor decide, the winding bits stay out of it.
        if !drawing.isAntialiased { device.setMultisampling(false) }
        defer { if !drawing.isAntialiased { device.setMultisampling(true) } }
        submit(vertices, program: program, uniforms: uniforms, texture: texture, blend: blend, stencil: clipTest(state.clip), scissor: state.clip.region)
    }

    /// The triangles of an image: device positions with texture coordinates.
    func imageVertices(for image: GraphicsImage, _ drawing: ImageDrawing, transform: AffineTransform3D) -> [Float] {
        let d = drawing.destination
        let scale = max(image.scale, 1e-9)
        let w = Double(image.width), h = Double(image.height)
        func emit(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ u0: Double, _ v0: Double, _ u1: Double, _ v1: Double, into out: inout [Float]) {
            let p00 = transform.apply(to: Point3D(x: x0, y: y0)), p10 = transform.apply(to: Point3D(x: x1, y: y0))
            let p01 = transform.apply(to: Point3D(x: x0, y: y1)), p11 = transform.apply(to: Point3D(x: x1, y: y1))
            func v(_ p: Point3D, _ u: Double, _ t: Double) { out += [Float(p.x), Float(p.y), Float(u), Float(t)] }
            v(p00, u0, v0); v(p10, u1, v0); v(p01, u0, v1)
            v(p10, u1, v0); v(p11, u1, v1); v(p01, u0, v1)
        }
        var out: [Float] = []
        if drawing.resizingMode == .tile {
            emit(d.minX, d.minY, d.maxX, d.maxY, 0, 0, d.size.width * scale / w, d.size.height * scale / h, into: &out)
            return out
        }
        let insets = drawing.capInsets
        let xs = Self.breaks(d.minX, d.maxX, Double(insets.leading), Double(insets.trailing), w, scale)
        let ys = Self.breaks(d.minY, d.maxY, Double(insets.top), Double(insets.bottom), h, scale)
        for yi in 0..<(ys.count - 1) {
            for xi in 0..<(xs.count - 1) {
                guard xs[xi + 1].position > xs[xi].position, ys[yi + 1].position > ys[yi].position else { continue }
                emit(xs[xi].position, ys[yi].position, xs[xi + 1].position, ys[yi + 1].position,
                     xs[xi].source / w, ys[yi].source / h, xs[xi + 1].source / w, ys[yi + 1].source / h, into: &out)
            }
        }
        return out
    }

    /// The edges of the nine-slice cells along one axis: destination positions with the source position (in pixels) at each.
    private static func breaks(_ d0: Double, _ d1: Double, _ lo: Double, _ hi: Double, _ length: Double, _ scale: Double) -> [(position: Double, source: Double)] {
        let innerStart = min(max(d0 + max(0, lo), d0), d1), innerEnd = max(min(d1 - max(0, hi), d1), innerStart)
        let positions = [d0, innerStart, innerEnd, d1]
        return positions.map { ($0, Software.ImageSampler.map($0, d0, d1, lo, hi, length, scale)) }
    }
}
