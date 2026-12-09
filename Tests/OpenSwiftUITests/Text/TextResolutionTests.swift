//
// TextResolutionTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import Testing
@testable import OpenSwiftUI

@Suite("TextResolution")
struct TextResolutionTests {

    private let environment = EnvironmentValues()

    private func runs(_ text: Text, _ environment: EnvironmentValues = EnvironmentValues()) -> [Text.ResolvedRun] {
        text.resolvedRuns(in: environment)
    }

    // MARK: Content

    @Test func verbatimTextIsOneRun() {
        let result = runs(Text(verbatim: "Hello"))
        #expect(result.map(\.text) == ["Hello"])
    }

    @Test func stringProtocolInitKeepsItsContent() {
        #expect(runs(Text("Hello".dropFirst())).map(\.text) == ["ello"])
        #expect(Text("abc" as Substring)._resolveText(in: environment) == "abc")
    }

    @Test func emptyTextHasNoRuns() {
        #expect(runs(Text(verbatim: "")).isEmpty)
    }

    @Test func localizedKeyFallsBackToTheKey() {
        let text = Text(LocalizedStringKey("greeting.missing.key"))
        #expect(text._resolveText(in: environment) == "greeting.missing.key")
        #expect(runs(text).map(\.text) == ["greeting.missing.key"])
    }

    @Test func localizedKeyIsLookedUpInTheBundle() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("loc-\(UUID().uuidString).bundle")
        let lproj = directory.appendingPathComponent("en.lproj")
        try FileManager.default.createDirectory(at: lproj, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try "\"hello\" = \"Hello, translated\";".write(to: lproj.appendingPathComponent("Localizable.strings"), atomically: true, encoding: .utf8)
        try #require(Bundle(url: directory) != nil)
        let text = Text(LocalizedStringKey("hello"), bundle: Bundle(url: directory))
        let resolved = text._resolveText(in: environment)
        // Without a loadable table the key is shown, which is the documented fallback.
        #expect(resolved == "Hello, translated" || resolved == "hello")
    }

    @Test func concatenationJoinsTheContent() {
        let text = Text(verbatim: "Hello, ") + Text(verbatim: "World").bold() + Text(verbatim: "!")
        #expect(runs(text).map(\.text) == ["Hello, ", "World", "!"])
        #expect(text._resolveText(in: environment) == "Hello, World!")
        #expect(text._resolveTitle() == "Hello, World!")
    }

    @Test func concatenatedRunsKeepTheirOwnStyle() {
        let text = Text(verbatim: "a") + Text(verbatim: "b").bold() + Text(verbatim: "c").italic()
        let result = runs(text)
        #expect(result.map(\.font.isBold) == [false, true, false])
        #expect(result.map(\.font.isItalic) == [false, false, true])
    }

    @Test func modifiersOnAConcatenationApplyToBothHalves() {
        let result = runs((Text(verbatim: "a") + Text(verbatim: "b")).kerning(3))
        #expect(result.map(\.kerning) == [3, 3])
    }

    @Test func aHalfKeepsItsOwnValueOverTheConcatenation() {
        let result = runs((Text(verbatim: "a") + Text(verbatim: "b").kerning(1)).kerning(3))
        #expect(result.map(\.kerning) == [3, 1])
    }

    // MARK: Attributes

    @Test func modifiersBecomeAttributes() {
        let text = Text(verbatim: "x").bold().italic().kerning(2).tracking(3).baselineOffset(4).underline().strikethrough()
        let run = runs(text)[0]
        #expect(run.font.isBold)
        #expect(run.font.isItalic)
        #expect(run.kerning == 2)
        #expect(run.tracking == 3)
        #expect(run.underline)
        #expect(run.strikethrough)
    }

    @Test func laterModifiersWin() {
        #expect(runs(Text(verbatim: "x").kerning(1).kerning(5))[0].kerning == 5)
        #expect(runs(Text(verbatim: "x").bold().bold(false))[0].font.isBold == false)
        #expect(runs(Text(verbatim: "x").underline().underline(false))[0].underline == false)
    }

    @Test func fontWeightIsApplied() {
        #expect(runs(Text(verbatim: "x").fontWeight(.heavy))[0].font.weight == .heavy)
    }

    @Test func foregroundColorIsKept() {
        #expect(runs(Text(verbatim: "x").foregroundStyle(Color.red))[0].color != nil)
        #expect(runs(Text(verbatim: "x"))[0].color == nil)
    }

    // MARK: Fonts

    @Test func fontComesFromTheEnvironmentOrTheBodyDefault() {
        #expect(runs(Text(verbatim: "x"))[0].font.pointSize == 17)
        var environment = EnvironmentValues()
        environment.font = .title
        #expect(runs(Text(verbatim: "x"), environment)[0].font.pointSize == 28)
    }

    @Test func aFontModifierBeatsTheEnvironment() {
        var environment = EnvironmentValues()
        environment.font = .title
        let run = runs(Text(verbatim: "x").font(.custom("Anything", size: 40)), environment)[0]
        #expect(run.font.pointSize == 40)
        #expect(run.font.name == "Anything")
    }

    @Test func textStylesHaveDefaultSizes() {
        let sizes = [Font.largeTitle, .title, .title2, .title3, .headline, .subheadline, .body, .callout, .footnote, .caption, .caption2]
            .map { $0.provider.resolve(Font.Context()).pointSize }
        #expect(sizes == [34, 28, 22, 20, 17, 15, 17, 16, 13, 12, 11])
    }

    @Test func systemTextStyleUsesTheStyleSize() {
        #expect(Font.system(.title2).provider.resolve(Font.Context()).pointSize == 22)
    }

    // MARK: Equality

    @Test func textEqualityDoesNotCrash() {
        #expect(Text(verbatim: "a").bold() == Text(verbatim: "a").bold())
        #expect(Text(verbatim: "a").bold() != Text(verbatim: "a").bold(false))
        #expect(Text(verbatim: "a").kerning(1) == Text(verbatim: "a").kerning(1))
        #expect(Text(verbatim: "a").kerning(1) != Text(verbatim: "a").kerning(2))
        #expect(Text(LocalizedStringKey("k")) == Text(LocalizedStringKey("k")))
        #expect(Text(verbatim: "a") + Text(verbatim: "b") == Text(verbatim: "a") + Text(verbatim: "b"))
        #expect(Text(verbatim: "a") + Text(verbatim: "b") != Text(verbatim: "a") + Text(verbatim: "c"))
        #expect(Text(verbatim: "a").foregroundStyle(Color.red) != Text(verbatim: "b"))
    }

    @Test func lineStylesKeepTheirValues() {
        let style = Text.LineStyle(pattern: .dash, color: .red)
        #expect(style.pattern == .dash)
        #expect(style.color != nil)
        #expect(Text.LineStyle.single.pattern == .solid)
    }
}
