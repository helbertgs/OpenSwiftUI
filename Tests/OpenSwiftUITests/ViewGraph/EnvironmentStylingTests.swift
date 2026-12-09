//
// EnvironmentStylingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

@MainActor @Suite("EnvironmentStyling")
struct EnvironmentStylingTests {

    private let size = Size3D(width: 100, height: 100)

    private func textShading(_ list: DisplayList) -> GraphicsContext.ResolvedShading? {
        for leaf in list.leaves {
            if case .text(let resolved, _) = leaf.value {
                // A style set on the text itself colors its parts; otherwise the whole text takes the environment's.
                return resolved.recorded?.partShadings.compactMap { $0 }.first ?? resolved.recorded?.shading
            }
        }
        return nil
    }

    private func shapeShadings(_ list: DisplayList) -> [GraphicsContext.ResolvedShading] {
        list.leaves.compactMap { if case .shape(_, let shading, _) = $0.value { shading } else { nil } }
    }

    // MARK: - foregroundStyle

    @Test func aTextForegroundStyleResolvesRed() {
        let list = displayList(of: FontFixtures.text("A").foregroundStyle(.red), size: size)
        #expect(textShading(list) == .color(.of(.red)))
    }

    @Test func aShapeForegroundStyleFillsBlue() {
        let list = displayList(of: Circle().foregroundStyle(.blue), size: size)
        #expect(shapeShadings(list) == [.color(.of(.blue))])
    }

    @Test func theStyleReachesTheDescendants() {
        let list = displayList(of: VStack {
            FontFixtures.text("A")
            Rectangle().frame(width: 10, height: 10)
        }.foregroundStyle(Color.green), size: size)
        #expect(textShading(list) == .color(.of(.green)))
        #expect(shapeShadings(list) == [.color(.of(.green))])
    }

    @Test func aDescendantStyleWinsOverTheAncestor() {
        let list = displayList(of: VStack {
            Rectangle().frame(width: 10, height: 10)
            Circle().foregroundStyle(.blue).frame(width: 10, height: 10)
        }.foregroundStyle(Color.green), size: size)
        #expect(shapeShadings(list) == [.color(.of(.green)), .color(.of(.blue))])
    }

    @Test func theModifierDoesNotChangeTheLayout() {
        #expect(measure(FixedBox(10, 20).foregroundStyle(.red), .unspecified) == Size3D(width: 10, height: 20))
        let list = displayList(of: FixedBox(10, 10).foregroundStyle(.red), size: Size3D(width: 30, height: 30))
        #expect(list.colorFrames == [[10, 10, 10, 10]])
    }

    // MARK: - foregroundColor

    @Test func foregroundColorWritesTheSameKey() {
        let color = displayList(of: Circle().foregroundColor(.blue), size: size)
        let style = displayList(of: Circle().foregroundStyle(.blue), size: size)
        #expect(color.isEquivalent(to: style))
    }

    @Test func aNilForegroundColorResetsTheStyle() {
        let list = displayList(of: Circle().foregroundColor(nil).foregroundStyle(.red).foregroundColor(nil), size: size)
        #expect(shapeShadings(list) == [.color(.of(.black))])
        let inner = displayList(of: Circle().foregroundColor(nil), size: size, environment: {
            var environment = EnvironmentValues()
            environment.foregroundStyle = AnyShapeStyle(Color.red)
            return environment
        }())
        #expect(shapeShadings(inner) == [.color(.of(.black))])
    }

    // MARK: - font

    @Test func theFontReachesTheText() {
        _ = FontFixtures.text("")
        let view = VStack { Text(verbatim: "AA AA") }.font(.custom(FontFixtures.tinyName, size: 50))
        #expect(measure(view, .unspecified) == Size3D(width: 165, height: 60))
    }

    @Test func aNilFontResetsTheFont() {
        _ = FontFixtures.text("")
        var environment = EnvironmentValues()
        environment.font = .custom(FontFixtures.tinyName, size: 50)
        let withFont = measure(Text(verbatim: "AA AA"), .unspecified, environment: environment)
        #expect(withFont == Size3D(width: 165, height: 60))
        #expect(measure(VStack { Text(verbatim: "AA AA") }.font(nil), .unspecified, environment: environment) != withFont)
    }

    // MARK: - Environment

    @Test func environmentKeyPathsAreWritten() {
        let list = displayList(of: Circle().environment(\.foregroundStyle, AnyShapeStyle(Color.orange)), size: size)
        #expect(shapeShadings(list) == [.color(.of(.orange))])
    }

    @Test func theEnvironmentFollowsItsValue() {
        struct Tinted : View {
            var color: Color
            var body: some View { Circle().foregroundStyle(color) }
        }
        let graph = ViewGraph(rootView: Tinted(color: .red), size: Size3D(width: 10, height: 10))
        #expect(shapeShadings(graph.displayList().0) == [.color(.of(.red))])
        graph.setRootView(Tinted(color: .blue))
        #expect(shapeShadings(graph.displayList().0) == [.color(.of(.blue))])
    }
}
