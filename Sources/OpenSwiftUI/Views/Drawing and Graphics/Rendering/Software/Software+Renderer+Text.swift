//
// Software+Renderer+Text.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial

extension Software.Renderer.Engine {

    /// Draws laid-out text.
    ///
    /// Under a translation and a uniform scale each glyph is a cached coverage bitmap rendered at the device size and
    /// placed on whole pixels. Under any other transform (rotation, skew, a non-uniform scale or a mirror) the glyph
    /// outlines are filled instead, so the text stays sharp and correctly oriented.
    mutating func drawText(_ text: GraphicsContext.ResolvedText, origin: Point3D, _ state: Software.Renderer.State) throws(RenderingError) {
        guard let recorded = text.recorded else { return }
        let t = state.transform.components2D
        let isUpright = abs(t.b) < 1e-9 && abs(t.c) < 1e-9 && t.a > 0 && abs(t.a - t.d) < 1e-9 * max(1, abs(t.a))
        let defaultPaint = try Software.Paint(recorded.shading, transform: state.transform)
        var paints: [Software.Paint?] = []
        for shading in recorded.partShadings {
            if let shading {
                paints.append(try Software.Paint(shading, transform: state.transform))
            } else {
                paints.append(nil)
            }
        }

        for line in recorded.layout.lines {
            for placed in line.glyphs {
                let part = text.parts[placed.run]
                guard let paint = paints[placed.run] ?? defaultPaint else { continue }
                let pointSize = part.run.pointSize
                let x = origin.x + placed.x
                let y = origin.y + placed.y - part.style.baselineOffset
                if isUpright {
                    let pixelSize = pointSize * t.a
                    let glyph = GlyphCache.shared.glyph(placed.glyph, in: part.run.face, pixelSize: pixelSize)
                    guard !glyph.isEmpty else { continue }
                    let left = Int((t.a * x + t.tx).rounded()) + glyph.bearingX
                    let top = Int((t.d * y + t.ty).rounded()) - glyph.bearingY
                    guard let mask = CoverageMask(bitmap: glyph.bitmap, width: glyph.width, height: glyph.height, x: left, y: top,
                                                  surfaceWidth: rootWidth, surfaceHeight: rootHeight) else { continue }
                    fill(mask: mask, paint: paint, state)
                } else {
                    let outline = GlyphCache.shared.outline(placed.glyph, in: part.run.face, pointSize: pointSize)
                    guard !outline.isEmpty else { continue }
                    try fill(outline.applying(AffineTransform3D.translation(x: x, y: y)), evenOdd: false, paint: paint, state)
                }
            }
            try drawDecorations(of: line, text: text, origin: origin, paints: paints, defaultPaint: defaultPaint, state)
        }
    }

    /// Underlines and strikethroughs, one bar per stretch of a line that shares a run.
    private mutating func drawDecorations(of line: TextLayout.Line, text: GraphicsContext.ResolvedText, origin: Point3D,
                                          paints: [Software.Paint?], defaultPaint: Software.Paint?, _ state: Software.Renderer.State) throws(RenderingError) {
        var index = 0
        while index < line.glyphs.count {
            let run = line.glyphs[index].run
            var end = index
            while end + 1 < line.glyphs.count, line.glyphs[end + 1].run == run { end += 1 }
            defer { index = end + 1 }
            let style = text.parts[run].style
            guard style.underline || style.strikethrough, let paint = paints[run] ?? defaultPaint else { continue }
            let size = text.parts[run].run.pointSize
            let thickness = max(size / 16, 0.5)
            let left = origin.x + line.glyphs[index].x
            let width = line.glyphs[end].x + line.glyphs[end].advance - line.glyphs[index].x
            let baseline = origin.y + line.baseline - style.baselineOffset
            if style.underline {
                try fill(Path(Rect3D(x: left, y: baseline + size * 0.12, width: width, height: thickness)), evenOdd: false, paint: paint, state)
            }
            if style.strikethrough {
                try fill(Path(Rect3D(x: left, y: baseline - size * 0.3 - thickness / 2, width: width, height: thickness)), evenOdd: false, paint: paint, state)
            }
        }
    }
}
