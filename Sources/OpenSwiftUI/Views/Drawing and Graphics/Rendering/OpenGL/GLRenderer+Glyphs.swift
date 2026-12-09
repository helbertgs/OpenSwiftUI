//
// GLRenderer+Glyphs.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension GLRenderer {

    /// One glyph ready to draw: where its quad goes and where its coverage sits in the atlas.
    struct GlyphQuad {
        var run: Int
        var page: Int
        var key: AtlasKey
        var rect: Rect3D
        var uv: (Double, Double, Double, Double)
    }

    /// Draws laid-out text.
    ///
    /// Under a translation and a uniform scale each glyph is a coverage bitmap at the device size, placed on whole pixels in an atlas
    /// page. The quads of a page are batched, and `Internal/Text` multiplies the `R8` coverage by the shading color. Under any other
    /// transform the glyph outlines are filled instead. A shading that is not a plain color also fills outlines.
    func drawText(_ text: GraphicsContext.ResolvedText, origin: Point3D, _ state: State) throws(RenderingError) {
        guard let recorded = text.recorded else { return }
        let t = state.transform.components2D
        let isUpright = abs(t.b) < 1e-9 && abs(t.c) < 1e-9 && t.a > 0 && abs(t.a - t.d) < 1e-9 * max(1, abs(t.a))

        var shadings: [GraphicsContext.ResolvedShading] = []
        for index in text.parts.indices {
            shadings.append(index < recorded.partShadings.count ? (recorded.partShadings[index] ?? recorded.shading) : recorded.shading)
        }
        func solidColor(_ shading: GraphicsContext.ResolvedShading) -> Color.Resolved? {
            switch shading {
            case .color(let c): return c
            case .levels(let levels): return levels.first.flatMap(solidColor)
            default: return nil
            }
        }

        let blend = try fixedFunctionBlend(state.blendMode)
        for line in recorded.layout.lines {
            var quads: [GlyphQuad] = []
            for placed in line.glyphs {
                let part = text.parts[placed.run]
                let pointSize = part.run.pointSize
                let x = origin.x + placed.x
                let y = origin.y + placed.y - part.style.baselineOffset
                if isUpright, solidColor(shadings[placed.run]) != nil {
                    let pixelSize = pointSize * t.a
                    let glyph = GlyphCache.shared.glyph(placed.glyph, in: part.run.face, pixelSize: pixelSize)
                    guard !glyph.isEmpty else { continue }
                    let key = AtlasKey(face: part.run.face.identity, pixelSize: pixelSize.bitPattern)
                    var atlas = atlases[key] ?? Font.Atlas(face: part.run.face.identity, pixelSize: pixelSize)
                    guard let placedGlyph = atlas.add(glyph: glyph), let placement = atlas.placements[glyph.index] else { continue }
                    atlases[key] = atlas
                    let left = Int((t.a * x + t.tx).rounded()) + glyph.bearingX
                    let top = Int((t.d * y + t.ty).rounded()) - glyph.bearingY
                    quads.append(GlyphQuad(
                        run: placed.run, page: placement.page, key: key,
                        rect: Rect3D(x: Double(left), y: Double(top), width: Double(glyph.width), height: Double(glyph.height)),
                        uv: (placedGlyph.uv.u0, placedGlyph.uv.v0, placedGlyph.uv.u1, placedGlyph.uv.v1)
                    ))
                } else {
                    guard let paint = try paint(for: shadings[placed.run], opacity: state.opacity, transform: state.transform) else { continue }
                    let outline = GlyphCache.shared.outline(placed.glyph, in: part.run.face, pointSize: pointSize)
                    guard !outline.isEmpty else { continue }
                    let polylines = PathFlattener.Cache.shared.flatten(outline.applying(AffineTransform3D.translation(x: x, y: y)), transform: state.transform)
                    try fill(polylines: polylines, evenOdd: false, paint: paint, state)
                }
            }
            try drawGlyphQuads(quads, shadings: shadings, blend: blend, state)
            try drawDecorations(of: line, text: text, origin: origin, shadings: shadings, state)
        }
    }

    /// Batches the quads of one line per atlas page and shading color.
    private func drawGlyphQuads(_ quads: [GlyphQuad], shadings: [GraphicsContext.ResolvedShading], blend: GLBlendState, _ state: State) throws(RenderingError) {
        guard !quads.isEmpty else { return }
        let program = try shaders.program(for: .text)
        let stencil = clipTest(state.clip)
        var current: (key: AtlasKey, page: Int, run: Int)?
        var texture: GLTexture?
        for quad in quads {
            if current == nil || current!.key != quad.key || current!.page != quad.page || current!.run != quad.run {
                batch.flush()
                guard let atlas = atlases[quad.key] else { continue }
                // Pages are uploaded once, and again only when glyphs were added to them.
                texture = try textures.texture(for: atlas.pages[quad.page])
                var uniforms = ShaderUniforms()
                uniforms.set("uAtlas", .sampler(0))
                let color = Self.premultiplied(shadings[quad.run], opacity: state.opacity)
                uniforms.set("uColor", .vec4(color.x, color.y, color.z, color.w))
                uniforms.set("uProjection", .mat4(projection))
                program.apply(uniforms)
                current = (quad.key, quad.page, quad.run)
            }
            guard let texture else { continue }
            submit(GLRendererGeometry.quad(quad.rect, uv: quad.uv), program: program, uniforms: nil, texture: texture,
                   blend: blend, stencil: stencil, scissor: state.clip.region, flush: false)
        }
        batch.flush()
    }

    /// The premultiplied linear color of a solid shading, with its alpha scaled by `opacity`.
    private static func premultiplied(_ shading: GraphicsContext.ResolvedShading, opacity: Double) -> SIMD4<Double> {
        switch shading {
        case .color(let c):
            let a = c.opacity * opacity
            return SIMD4(c.linearRed * a, c.linearGreen * a, c.linearBlue * a, a)
        case .levels(let levels):
            return levels.first.map { premultiplied($0, opacity: opacity) } ?? .zero
        default:
            return .zero
        }
    }

    /// Underlines and strikethroughs, one bar per stretch of a line that shares a run.
    private func drawDecorations(
        of line: TextLayout.Line, text: GraphicsContext.ResolvedText, origin: Point3D, shadings: [GraphicsContext.ResolvedShading], _ state: State
    ) throws(RenderingError) {
        var index = 0
        while index < line.glyphs.count {
            let run = line.glyphs[index].run
            var end = index
            while end + 1 < line.glyphs.count, line.glyphs[end + 1].run == run { end += 1 }
            defer { index = end + 1 }
            let style = text.parts[run].style
            guard style.underline || style.strikethrough else { continue }
            let size = text.parts[run].run.pointSize
            let thickness = max(size / 16, 0.5)
            let left = origin.x + line.glyphs[index].x
            let width = line.glyphs[end].x + line.glyphs[end].advance - line.glyphs[index].x
            let baseline = origin.y + line.baseline - style.baselineOffset
            if style.underline {
                try fill(Path(Rect3D(x: left, y: baseline + size * 0.12, width: width, height: thickness)), evenOdd: false, shading: shadings[run], state)
            }
            if style.strikethrough {
                try fill(Path(Rect3D(x: left, y: baseline - size * 0.3 - thickness / 2, width: width, height: thickness)), evenOdd: false, shading: shadings[run], state)
            }
        }
    }
}
