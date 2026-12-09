//
// TextLayoutTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Testing
@testable import OpenSwiftUI

/// All numbers come from `tiny-test.ttf` at 100 pt: "A" advances 70, "I" 35, every unmapped character
/// (the space, "…" and ".") is glyph 0 and advances 50. The ascender is 80 and the line height 120.
@Suite("TextLayout")
struct TextLayoutTests {

    private func layout(_ text: String, size: Double = 100, kerning: Double = 0, tracking: Double = 0, _ options: TextLayout.Options = .init()) throws -> TextLayout {
        let run = TextLayout.Run(text: text, face: try FontFixtures.tinyFace(), pointSize: size, kerning: kerning, tracking: tracking)
        return TextLayout(runs: [run], options: options)
    }

    private func glyphs(_ line: TextLayout.Line) -> [UInt32] { line.glyphs.map(\.glyph) }

    // MARK: Wrapping

    @Test func shortTextStaysOnOneLine() throws {
        let result = try layout("AA AA")
        #expect(result.lines.count == 1)
        #expect(result.size.width == 330)
        #expect(result.size.height == 120)
    }

    @Test func firstBaselineIsTheAscenderFromTheTop() throws {
        let result = try layout("A")
        #expect(result.firstBaseline == 80)
        #expect(result.lines[0].top == 0)
        #expect(result.lines[0].glyphs[0].y == 80)
    }

    @Test func wrapsAtWhitespace() throws {
        let result = try layout("AA AA", .init(width: 300))
        #expect(result.lines.count == 2)
        #expect(result.lines.map { glyphs($0) } == [[1, 1], [1, 1]])
        #expect(result.lastBaseline == 200) // 80 + one line height
        #expect(result.size.height == 240)
        #expect(result.size.width == 140) // the dropped space is not part of the width
    }

    @Test func aWordThatFitsAloneMovesWholeToTheNextLine() throws {
        let result = try layout("A AAA", .init(width: 220))
        #expect(result.lines.map { glyphs($0) } == [[1], [1, 1, 1]])
    }

    @Test func breaksInsideAWordOnlyWhenItIsTooWide() throws {
        let result = try layout("AAAA", .init(width: 100))
        #expect(result.lines.count == 4)
        #expect(result.lines.allSatisfy { $0.glyphs.count == 1 })
    }

    @Test func aGlyphWiderThanTheLayoutStillGetsALine() throws {
        let result = try layout("AA", .init(width: 10))
        #expect(result.lines.count == 2)
    }

    @Test func hardBreaksStartNewLines() throws {
        let result = try layout("A\nAA\n\nA")
        #expect(result.lines.count == 4)
        #expect(result.lines.map(\.glyphs.count) == [1, 2, 0, 1])
    }

    @Test func noWidthMeansNoWrapping() throws {
        let result = try layout(String(repeating: "A ", count: 40))
        #expect(result.lines.count == 1)
    }

    @Test func emptyTextHasNoLines() throws {
        let result = try layout("")
        #expect(result.lines.isEmpty)
        #expect(result.size == .zero)
        #expect(result.firstBaseline == 0)
    }

    @Test func glyphsAdvanceFromTheLineStart() throws {
        let line = try layout("AIA").lines[0]
        #expect(line.glyphs.map(\.x) == [0, 70, 105])
    }

    // MARK: Alignment and spacing

    @Test func alignmentPlacesEachLineInTheLayoutWidth() throws {
        let leading = try layout("AA", .init(width: 300, alignment: .leading)).lines[0]
        let center = try layout("AA", .init(width: 300, alignment: .center)).lines[0]
        let trailing = try layout("AA", .init(width: 300, alignment: .trailing)).lines[0]
        #expect(leading.x == 0)
        #expect(center.x == 80)
        #expect(trailing.x == 160)
        #expect(trailing.glyphs[0].x == 160)
    }

    @Test func alignmentWithoutAWidthUsesTheWidestLine() throws {
        let result = try layout("AAA\nA", .init(alignment: .trailing))
        #expect(result.lines[0].x == 0)
        #expect(result.lines[1].x == 140)
    }

    @Test func lineSpacingAddsSpaceBetweenLines() throws {
        let result = try layout("A\nA\nA", .init(lineSpacing: 10))
        #expect(result.lines.map(\.baseline) == [80, 210, 340])
        #expect(result.size.height == 380) // no spacing after the last line
    }

    // MARK: Kerning and tracking

    @Test func kerningWidensEveryGlyph() throws {
        #expect(try layout("AA", kerning: 5).size.width == 150)
    }

    @Test func trackingIsNotAppliedAfterTheLastGlyphOfALine() throws {
        let result = try layout("AAA", tracking: 10)
        #expect(result.size.width == 230) // 3 × 70 + 2 × 10
        let wrapped = try layout("AA AA", tracking: 10, .init(width: 150))
        #expect(wrapped.lines.count == 2) // "AA" is 150 wide and fits exactly
    }

    @Test func trackingMovesTheGlyphsApart() throws {
        let line = try layout("AA", tracking: 10).lines[0]
        #expect(line.glyphs.map(\.x) == [0, 80])
    }

    // MARK: Line limit and truncation

    @Test func lineLimitStopsAfterNLines() throws {
        let result = try layout("A\nA\nA", .init(lineLimit: 2))
        #expect(result.lines.count == 2)
    }

    @Test func textThatFitsTheLimitIsNotTruncated() throws {
        let result = try layout("A\nA", .init(lineLimit: 2))
        #expect(result.lines.allSatisfy { !$0.isTruncated })
    }

    @Test func tailTruncationEndsWithAnEllipsis() throws {
        let result = try layout("AA AA", .init(width: 300, lineLimit: 1, truncation: .tail))
        #expect(result.lines.count == 1)
        #expect(glyphs(result.lines[0]) == [1, 1, 0])
        #expect(result.lines[0].isTruncated)
        #expect(result.size.width <= 300)
    }

    @Test func headTruncationStartsWithAnEllipsis() throws {
        let result = try layout("AA AA", .init(width: 300, lineLimit: 1, truncation: .head))
        #expect(glyphs(result.lines[0]) == [0, 1, 1])
        #expect(result.size.width <= 300)
    }

    @Test func middleTruncationKeepsBothEnds() throws {
        let result = try layout("AA AA", .init(width: 300, lineLimit: 1, truncation: .middle))
        #expect(glyphs(result.lines[0]) == [1, 0, 1, 1])
        #expect(result.size.width <= 300)
    }

    @Test func lastVisibleLineTakesTheRestOfItsParagraph() throws {
        let result = try layout("AA AA AA", .init(width: 300, lineLimit: 2))
        #expect(result.lines.count == 2)
        #expect(!result.lines[0].isTruncated)
        #expect(result.lines[1].isTruncated)
        #expect(result.size.width <= 300)
    }

    @Test func aHardBreakTruncatesWithoutAWidth() throws {
        let result = try layout("A\nA", .init(lineLimit: 1))
        #expect(glyphs(result.lines[0]) == [1, 0])
    }

    // MARK: Several runs

    @Test func runsShareALineAndUseTheTallestMetrics() throws {
        let face = try FontFixtures.tinyFace()
        let small = TextLayout.Run(text: "A", face: face, pointSize: 50)
        let large = TextLayout.Run(text: "A", face: face, pointSize: 100)
        let result = TextLayout(runs: [small, large])
        #expect(result.lines.count == 1)
        #expect(result.lines[0].glyphs.map(\.run) == [0, 1])
        #expect(result.lines[0].glyphs.map(\.x) == [0, 35])
        #expect(result.firstBaseline == 80)
        #expect(result.size.height == 120)
    }
}
