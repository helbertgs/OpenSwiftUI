//
// SceneReactivityTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Scene outputs must keep following the scene value held in the graph, as the
/// view flow does, instead of being frozen when `_makeScene` runs.
@MainActor
struct SceneReactivityTests {
    @Test func `window id and title follow the scene`() {
        let fixture = SceneFixture(makeWindow(title: "First", id: "first"))

        #expect(fixture.outputs.id.wrappedValue == "first")
        #expect(fixture.outputs.title.wrappedValue?._resolveTitle() == "First")

        fixture.update(makeWindow(title: "Second", id: "second"))

        #expect(fixture.outputs.id.wrappedValue == "second")
        #expect(fixture.outputs.title.wrappedValue?._resolveTitle() == "Second")
    }

    @Test func `default size follows the scene`() {
        let fixture = SceneFixture(makeSizedWindow(width: 900, height: 450))

        #expect(fixture.outputs.size.wrappedValue == Size3D(width: 900, height: 450))

        fixture.update(makeSizedWindow(width: 640, height: 480))

        #expect(
            fixture.outputs.size.wrappedValue == Size3D(width: 640, height: 480),
            "The default size must follow the modifier stored in the scene attribute",
        )
    }

    @Test func `modifier does not change the wrapped window outputs`() {
        let fixture = SceneFixture(makeSizedWindow(width: 900, height: 450))

        #expect(fixture.outputs.id.wrappedValue == "id")
        #expect(fixture.outputs.title.wrappedValue?._resolveTitle() == "title")
        #expect(fixture.outputs.position.wrappedValue == .zero)
    }

    @Test func `outermost default size wins`() {
        let scene = Window("title", id: "id") { Text("content") }
            .defaultSize(Size3D(width: 100, height: 100))
            .defaultSize(Size3D(width: 300, height: 200))
        let fixture = SceneFixture(scene)

        #expect(fixture.outputs.size.wrappedValue == Size3D(width: 300, height: 200))
    }

    // MARK: - Helpers

    private func makeWindow(title: String, id: String) -> Window<Text> {
        Window(title, id: id) { Text("content") }
    }

    private func makeSizedWindow(width: Double, height: Double) -> some Scene {
        Window("title", id: "id") { Text("content") }
            .defaultSize(Size3D(width: width, height: height))
    }
}
