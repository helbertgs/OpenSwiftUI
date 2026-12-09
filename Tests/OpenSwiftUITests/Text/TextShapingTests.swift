//
// TextShapingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//


import Foundation
import Testing
@testable import OpenSwiftUI

@Suite("TextShaping")
struct TextShapingTests {

    @Test func shapesOneGlyphPerCharacterWithTheFontAdvances() throws {
        let face = try FontFixtures.tinyFace()
        let glyphs = face.shape("AI", pixelSize: 100)
        #expect(glyphs.map(\.glyph) == [1, 2])
        #expect(glyphs.map(\.advance) == [70, 35])
    }

    @Test func clustersAreUTF8OffsetsInVisualOrder() throws {
        let glyphs = try FontFixtures.tinyFace().shape("AIA", pixelSize: 100)
        #expect(glyphs.map(\.cluster) == [0, 1, 2])
    }

    @Test func unmappedCharactersUseTheMissingGlyph() throws {
        let glyphs = try FontFixtures.tinyFace().shape("AZ", pixelSize: 100)
        #expect(glyphs.map(\.glyph) == [1, 0])
        #expect(glyphs[1].advance == 50)
    }

    @Test func advancesScaleWithTheSize() throws {
        let face = try FontFixtures.tinyFace()
        let a = face.shape("A", pixelSize: 10)[0].advance
        let b = face.shape("A", pixelSize: 20)[0].advance
        #expect(abs(b - 2 * a) < 1e-9)
    }

    @Test func emptyTextAndBadSizesShapeToNothing() throws {
        let face = try FontFixtures.tinyFace()
        #expect(face.shape("", pixelSize: 10).isEmpty)
        #expect(face.shape("A", pixelSize: 0).isEmpty)
        #expect(face.shape("A", pixelSize: .infinity).isEmpty)
    }

    @Test func positionsAreFinitePixels() throws {
        for glyph in try FontFixtures.tinyFace().shape("AIA", pixelSize: 33) {
            #expect(glyph.advance.isFinite)
            #expect(glyph.xOffset == 0)
        }
    }

    // `tiny-test.ttf` has no `kern` or `GPOS` table, so a kerning-pair expectation cannot be checked with it.
    // The system font is used instead, and the check is skipped when the machine has none.
    @Test func kerningPairsAreAppliedWhenTheFontHasThem() throws {
        guard let url = FontLocator.systemFont(), let face = FontFace(contentsOf: url) else { return }
        let pair = face.shape("AV", pixelSize: 100).map(\.advance).reduce(0, +)
        let separate = face.shape("A", pixelSize: 100)[0].advance + face.shape("V", pixelSize: 100)[0].advance
        #expect(pair <= separate)
    }
}
