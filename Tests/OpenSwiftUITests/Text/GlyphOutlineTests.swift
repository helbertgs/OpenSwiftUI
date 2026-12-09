//
// GlyphOutlineTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//


import Foundation
import Testing
@testable import OpenSwiftUI

@Suite("GlyphOutline")
struct GlyphOutlineTests {

    @Test func outlineIsInPointsWithYDown() throws {
        let face = try FontFixtures.tinyFace()
        let path = face.outline(glyph: 1, pointSize: 100)
        let box = path.boundingRect
        #expect(abs(box.origin.x) < 1e-9)
        #expect(abs(box.origin.y + 70) < 1e-9) // above the baseline is negative y
        #expect(abs(box.size.width - 40) < 1e-9)
        #expect(abs(box.size.height - 70) < 1e-9)
    }

    @Test func outlineScalesWithThePointSize() throws {
        let face = try FontFixtures.tinyFace()
        let small = face.outline(glyph: 1, pointSize: 10).boundingRect
        let large = face.outline(glyph: 1, pointSize: 20).boundingRect
        #expect(abs(large.size.width - 2 * small.size.width) < 1e-9)
    }

    @Test func outlineIsAClosedContourOfStraightLines() throws {
        var moves = 0, lines = 0, curves = 0, closes = 0
        FontFixtures.tinyFaceOutlineElements { element in
            switch element {
            case .move: moves += 1
            case .line: lines += 1
            case .quadCurve, .curve: curves += 1
            case .closeSubpath: closes += 1
            }
        }
        #expect(moves == 1)
        #expect(closes == 1)
        #expect(lines >= 3)
        #expect(curves == 0)
    }

    @Test func glyphsWithoutAnOutlineGiveAnEmptyPath() throws {
        let face = try FontFixtures.tinyFace()
        #expect(face.outline(glyph: 0, pointSize: 100).isEmpty)
        #expect(face.outline(glyph: 1, pointSize: 0).isEmpty)
        #expect(face.outline(glyph: 1, pointSize: .nan).isEmpty)
    }

    @Test func outlineContainsItsCenterAndNotItsOutside() throws {
        let path = try FontFixtures.tinyFace().outline(glyph: 1, pointSize: 100)
        #expect(path.contains(Point3D(x: 20, y: -35)))
        #expect(!path.contains(Point3D(x: 60, y: -35)))
    }

    @Test func systemFontOutlinesHaveCurves() throws {
        guard let url = FontLocator.systemFont(), let face = FontFace(contentsOf: url) else { return }
        let path = face.outline(glyph: face.glyphIndex(for: "O"), pointSize: 100)
        #expect(!path.isEmpty)
        var curved = false
        path.forEach { if case .quadCurve = $0 { curved = true } else if case .curve = $0 { curved = true } }
        #expect(curved)
    }
}

extension FontFixtures {
    static func tinyFaceOutlineElements(_ body: (Path.Element) -> Void) {
        guard let face = try? tinyFace() else { return }
        face.outline(glyph: 1, pointSize: 100).forEach(body)
    }
}
