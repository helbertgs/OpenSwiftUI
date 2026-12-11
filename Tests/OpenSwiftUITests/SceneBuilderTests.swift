//
// SceneBuilderTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
struct SceneBuilderTests {
    @SceneBuilder
    private func conditional(_ flag: Bool) -> some Scene {
        if flag {
            Window("on", id: "on") { Text("on") }
        }
    }

    @SceneBuilder
    private func availability() -> some Scene {
        if #available(macOS 10.15, *) {
            Window("available", id: "available") { Text("available") }
        }
    }

    @SceneBuilder
    private func empty() -> some Scene {}

    @Test func `if true builds the window`() {
        let fixture = SceneFixture(conditional(true))
        #expect(fixture.outputs.id.wrappedValue == "on")
    }

    @Test func `if false builds an empty scene`() {
        let fixture = SceneFixture(conditional(false))
        #expect(fixture.outputs.id.wrappedValue == "")
        #expect(fixture.outputs.entries.wrappedValue.isEmpty)
    }

    @Test func `if available builds`() {
        let fixture = SceneFixture(availability())
        #expect(fixture.outputs.id.wrappedValue == "available")
    }

    @Test func `empty block builds`() {
        let fixture = SceneFixture(empty())
        #expect(fixture.outputs.id.wrappedValue == "")
    }

    @Test func `default size with width and height reaches the outputs`() {
        let scene = Window("t", id: "w") { Text("x") }.defaultSize(width: 120, height: 80)
        let fixture = SceneFixture(scene)
        #expect(fixture.outputs.size.wrappedValue == Size3D(width: 120, height: 80))
    }

    @Test func `environment members are public`() {
        var environment = EnvironmentValues()
        environment.displayScale = 2
        #expect(environment.pixelLength == 0.5)
        _ = environment.locale
        _ = environment.calendar
        _ = environment.timeZone
    }
}
