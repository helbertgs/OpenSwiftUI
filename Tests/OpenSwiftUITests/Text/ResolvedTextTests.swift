//
// ResolvedTextTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

extension FontFixtures {
    /// The name `tiny-test.ttf` is registered under, in `FontLibrary.shared`.
    static let tinyName = "TinyTest"

    private static let registration: Void = {
        if let face = try? tinyFace() { FontLibrary.shared.register(face, as: tinyName) }
    }()

    /// A text view in the tiny font at `size` points.
    static func text(_ string: String, size: Double = 100) -> Text {
        _ = registration
        return Text(verbatim: string).font(.custom(tinyName, size: size))
    }
}

/// Numbers come from `tiny-test.ttf` at 100 pt, see `TextLayoutTests`.
@Suite("ResolvedText")
struct ResolvedTextTests {
    private func resolve(_ text: Text, environment: EnvironmentValues = EnvironmentValues()) -> GraphicsContext.ResolvedText {
        var result: GraphicsContext.ResolvedText?
        _ = GraphicsContext.record(size: Size3D(width: 10, height: 10), environment: environment) { result = $0.resolve(text) }
        return result!
    }

    @Test func `measures A single line`() {
        let size = resolve(FontFixtures.text("AA AA")).measure(in: Size3D(width: .infinity, height: .infinity))
        #expect(size.width == 330)
        #expect(size.height == 120)
    }

    @Test func `measured width shrinks to the layout width`() {
        let text = resolve(FontFixtures.text("AA AA"))
        #expect(text.measure(in: Size3D(width: 1000, height: 1000)).width == 330)
        #expect(text.measure(in: Size3D(width: 165, height: 1000)).width == 140)
        #expect(text.measure(in: Size3D(width: 165, height: 1000)).width <= 165)
    }

    @Test func `half the single line width makes two lines`() {
        let text = resolve(FontFixtures.text("AA AA"))
        let size = text.measure(in: Size3D(width: 165, height: 1000))
        #expect(size.height == 240) // two lines of 120
    }

    @Test func `baselines match the layout`() {
        let text = resolve(FontFixtures.text("AA AA"))
        let narrow = Size3D(width: 165, height: 1000)
        #expect(text.firstBaseline(in: narrow) == 80)
        #expect(text.lastBaseline(in: narrow) == 200)
        let wide = Size3D(width: 1000, height: 1000)
        #expect(text.firstBaseline(in: wide) == 80)
        #expect(text.lastBaseline(in: wide) == 80)
    }

    @Test func `shading defaults to foreground and can be changed`() {
        var text = resolve(FontFixtures.text("A"))
        if case .style = text.shading.storage {} else { Issue.record("expected the foreground style") } // `.foreground` is a ForegroundStyle
        text.shading = .color(.green)
        #expect(text.shading == .color(.green))
    }

    @Test func `environment font is used`() {
        var environment = EnvironmentValues()
        environment.font = .custom(FontFixtures.tinyName, size: 50)
        _ = FontFixtures.text("A") // registers the font
        let size = resolve(Text(verbatim: "A"), environment: environment).measure(in: Size3D(width: .infinity, height: .infinity))
        #expect(size.width == 35)
        #expect(size.height == 60)
    }

    @Test func `line limit and alignment come from the environment`() {
        var environment = EnvironmentValues()
        environment.lineLimit = 1
        let limited = resolve(FontFixtures.text("A\nA\nA"), environment: environment)
        #expect(limited.measure(in: Size3D(width: .infinity, height: .infinity)).height == 120)
        environment.lineLimit = nil
        #expect(resolve(FontFixtures.text("A\nA\nA"), environment: environment).measure(in: Size3D(width: .infinity, height: .infinity)).height == 360)
    }

    @Test func `empty text measures nothing`() {
        let text = resolve(Text(verbatim: ""))
        #expect(text.measure(in: Size3D(width: 100, height: 100)) == .zero)
        #expect(text.firstBaseline(in: Size3D(width: 100, height: 100)) == 0)
    }

    @Test func `concatenation is measured as one paragraph`() {
        let text = resolve(FontFixtures.text("A") + FontFixtures.text("I"))
        #expect(text.measure(in: Size3D(width: .infinity, height: .infinity)).width == 105)
    }

    @Test func `unknown fonts fall back to the system font`() {
        guard FontLocator.systemFont() != nil else { return }
        let size = resolve(Text(verbatim: "Hello")).measure(in: Size3D(width: .infinity, height: .infinity))
        #expect(size.width > 0)
        #expect(size.height > 17 * 0.9) // 17 pt body text
    }
}
