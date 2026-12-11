//
// WindowTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
struct WindowTests {
    @Test func `title from A string`() {
        let window = Window("Title", id: "id") { Text("content") }

        #expect(window.title._resolveTitle() == "Title")
        #expect(window.id == "id")
    }

    @Test func `title from A text`() {
        let window = Window(Text("Title"), id: "id") { Text("content") }

        #expect(window.title._resolveTitle() == "Title")
    }

    @Test func `title from A localized key`() {
        let window = Window(LocalizedStringKey("title.key"), id: "id") { Text("content") }

        #expect(window.title._resolveTitle() == "title.key")
    }

    @Test func `content is evaluated once at creation`() {
        var evaluations = 0
        let window = Window("Title", id: "id") {
            evaluations += 1
            return Text("content")
        }

        _ = window.content
        _ = window.content

        #expect(evaluations == 1, "The content closure runs when the window is created, not on every read")
    }

    @Test func `outputs use the window identity`() {
        let fixture = SceneFixture(Window("Title", id: "main") { Text("content") })

        #expect(fixture.outputs.id.wrappedValue == "main")
        #expect(fixture.outputs.title.wrappedValue?._resolveTitle() == "Title")
    }

    @Test func `the entry makes A host for the content`() throws {
        let fixture = SceneFixture(Window("Title", id: "main") { Text("content") })
        let entry = try #require(fixture.outputs.entries.wrappedValue.first)
        let host = entry.makeRoot(entry.environment)

        #expect(entry.kind == .window)
        #expect(host.viewGraph.rootView is Attribute<Text>)
    }

    @Test func `the host is built in the environment of the scene`() throws {
        var environment = EnvironmentValues()
        environment.displayScale = 3
        let fixture = SceneFixture(Window("Title", id: "main") { Text("content") }, environment: environment)
        let entry = try #require(fixture.outputs.entries.wrappedValue.first)
        let host = entry.makeRoot(entry.environment)

        #expect(host.viewGraph.data.environment.displayScale == 3)
    }
}
