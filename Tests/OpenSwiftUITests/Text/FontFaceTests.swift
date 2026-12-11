//
// FontFaceTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
@testable import OpenSwiftUI
import Testing

enum FontFixtures {
    static var tiny: Data {
        get throws {
            let url = Bundle.module.resourceURL!.appendingPathComponent("Resources/Fonts/tiny-test.ttf")
            return try Data(contentsOf: url)
        }
    }

    static func tinyFace() throws -> FontFace {
        try #require(try FontFace(data: tiny))
    }
}

/// `tiny-test.ttf` has 1000 units per em, an ascender of 800, a descender of -200, a line gap of 200,
/// and three glyphs whose advances are 500, 700 and 350 units.
@Suite("FontFace")
struct FontFaceTests {
    @Test func `loads A valid font`() throws {
        let face = try FontFixtures.tinyFace()
        #expect(face.unitsPerEm == 1000)
        #expect(face.glyphCount == 3)
    }

    @Test func `rejects garbage and empty data`() {
        #expect(FontFace(data: Data()) == nil)
        #expect(FontFace(data: Data(repeating: 7, count: 400)) == nil)
        #expect(FontFace(contentsOf: URL(fileURLWithPath: "/no/such/font.ttf")) == nil)
    }

    @Test func `metrics scale from font units to points`() throws {
        let m = try FontFixtures.tinyFace().metrics(pointSize: 100)
        #expect(m.unitsPerEm == 1000)
        #expect(abs(m.ascender - 80) < 1e-9)
        #expect(abs(m.descender + 20) < 1e-9)
        #expect(abs(m.lineGap - 20) < 1e-9)
        // lineHeight = ascender - descender + lineGap
        #expect(abs(m.lineHeight - 120) < 1e-9)
    }

    @Test func `metrics are linear in the point size`() throws {
        let face = try FontFixtures.tinyFace()
        let a = face.metrics(pointSize: 10), b = face.metrics(pointSize: 20)
        #expect(abs(b.ascender - 2 * a.ascender) < 1e-9)
        #expect(abs(b.lineHeight - 2 * a.lineHeight) < 1e-9)
    }

    @Test func `cap and X height are nil without an OS 2 table`() throws {
        let m = try FontFixtures.tinyFace().metrics(pointSize: 100)
        #expect(m.capHeight == nil)
        #expect(m.xHeight == nil)
    }

    @Test func `each face has its own identity`() throws {
        let a = try FontFixtures.tinyFace(), b = try FontFixtures.tinyFace()
        #expect(a.identity != b.identity)
    }

    @Test func `missing characters map to glyph zero`() throws {
        #expect(try FontFixtures.tinyFace().glyphIndex(for: "\u{4E2D}") == 0)
    }

    @Test func `faces can be used from many threads`() async throws {
        let face = try FontFixtures.tinyFace()
        await withTaskGroup(of: Double.self) { group in
            for size in 1 ... 16 { group.addTask { face.metrics(pointSize: Double(size)).ascender } }
            var total = 0.0
            for await value in group { total += value }
            #expect(total > 0)
        }
    }

    @Test func `system font loads when present`() {
        guard let url = FontLocator.systemFont(), let face = FontFace(contentsOf: url) else { return }
        #expect(face.metrics(pointSize: 16).lineHeight > 16 * 0.8)
    }
}
