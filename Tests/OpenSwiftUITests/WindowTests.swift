//
// WindowTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
@testable import OpenSwiftUI

@MainActor
struct WindowTests {

    @Test func titleFromAString() {
        let window = Window("Title", id: "id") { Text("content") }

        #expect(window.title._resolveTitle() == "Title")
        #expect(window.id == "id")
    }

    @Test func titleFromAText() {
        let window = Window(Text("Title"), id: "id") { Text("content") }

        #expect(window.title._resolveTitle() == "Title")
    }

    @Test func titleFromALocalizedKey() {
        let window = Window(LocalizedStringKey("title.key"), id: "id") { Text("content") }

        #expect(window.title._resolveTitle() == "title.key")
    }

    @Test func contentIsEvaluatedOnceAtCreation() {
        var evaluations = 0
        let window = Window("Title", id: "id") {
            evaluations += 1
            return Text("content")
        }

        _ = window.content
        _ = window.content

        #expect(evaluations == 1, "The content closure runs when the window is created, not on every read")
    }

    @Test func outputsUseTheWindowIdentity() {
        let fixture = SceneFixture(Window("Title", id: "main") { Text("content") })

        #expect(fixture.outputs.id.wrappedValue == "main")
        #expect(fixture.outputs.title.wrappedValue?._resolveTitle() == "Title")
    }

    @Test func theSceneOwnsAHostForTheContent() throws {
        let fixture = SceneFixture(Window("Title", id: "main") { Text("content") })
        let host = try #require(fixture.outputs.host)

        #expect(host.viewGraph.rootView is Attribute<Text>)
        #expect(host.displayScale == 1)
    }

    @Test func theHostIsBuiltInTheEnvironmentOfTheScene() throws {
        var environment = EnvironmentValues()
        environment.displayScale = 3
        let fixture = SceneFixture(Window("Title", id: "main") { Text("content") }, environment: environment)
        let host = try #require(fixture.outputs.host)

        #expect(host.viewGraph.data.environment.displayScale == 3)
    }
}
