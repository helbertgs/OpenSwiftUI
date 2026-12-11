//
// SceneListTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

private struct TwoSceneApp: App {
    var body: some Scene {
        Window("First", id: "first") { Text("One") }
            .defaultSize(Size3D(width: 300, height: 200))
        WindowGroup("Second", id: "second") { Text("Two") }
    }
}

private struct ThreeSceneApp: App {
    var showMiddle = true

    var body: some Scene {
        Window("A", id: "a") { Text("A") }
        if showMiddle {
            Window("B", id: "b") { Text("B") }
        }
        UtilityWindow("C", id: "c") { Text("C") }
    }
}

@MainActor
@Suite("SceneList")
struct SceneListTests {
    private func entries(_ app: some App) -> [SceneEntry] {
        let appGraph = AppGraph(app: app)
        return withExtendedLifetime(appGraph) { appGraph.outputs.entries.wrappedValue }
    }

    @Test func `a tuple concatenates the entries of its children in order`() {
        let list = entries(TwoSceneApp())

        #expect(list.map(\.id) == ["first", "second"])
        #expect(list.map(\.kind) == [.window, .windowGroup])
    }

    @Test func `entries carry the title and the default size of their scene`() {
        let list = entries(TwoSceneApp())

        #expect(list[0].title?._resolveTitle() == "First")
        #expect(list[0].defaultSize == Size3D(width: 300, height: 200))
        #expect(list[1].defaultSize == nil)
    }

    @Test func `a false condition adds no entry`() {
        let list = entries(ThreeSceneApp(showMiddle: false))

        #expect(list.map(\.id) == ["a", "c"])
        #expect(list.map(\.kind) == [.window, .utilityWindow])
    }

    @Test func `building the scene does not create any host`() {
        // Entries are values: the root only exists after `makeRoot` is called.
        let appGraph = AppGraph(app: TwoSceneApp())
        let list = appGraph.outputs.entries.wrappedValue

        #expect(list.count == 2)
        let first = list[0].makeRoot(list[0].environment)
        let again = list[0].makeRoot(list[0].environment)
        #expect(first !== again)
    }

    @Test func `an empty block has no entries`() {
        struct EmptyApp: App {
            @SceneBuilder var body: some Scene {}
        }

        #expect(entries(EmptyApp()).isEmpty)
    }

    @Test func `a two scene app opens two windows`() {
        let appGraph = AppGraph(app: TwoSceneApp())
        let rig = WindowManagerRig()

        let windows = rig.manager.launch(appGraph.outputs.entries.wrappedValue)

        #expect(windows.count == 2)
        #expect(windows.map { rig.system.titles[$0.handle] } == ["First", "Second"])
        #expect(rig.system.geometry(of: windows[0].handle).width == 300)
        // The second scene has a content that measures zero, so it opens at the fallback size.
        #expect(rig.system.geometry(of: windows[1].handle).width != 0)
        #expect(rig.loop.windows.count == 2)
    }

    @Test func `each window of the list has its own content`() {
        let appGraph = AppGraph(app: TwoSceneApp())
        let rig = WindowManagerRig()
        let windows = rig.manager.launch(appGraph.outputs.entries.wrappedValue)

        #expect(windows[0].contentView !== windows[1].contentView)
    }

    @Test func `modifiers that are not applied yet pass the scenes through`() {
        struct ModifiedApp: App {
            var body: some Scene {
                Window("M", id: "m") { Text("M") }
                    .windowResizability(.contentSize)
                    .windowStyle(.hiddenTitleBar)
                    .commandsRemoved()
            }
        }

        #expect(entries(ModifiedApp()).map(\.id) == ["m"])
    }

    @Test func `the environment of the scene reaches the entry`() {
        struct EnvApp: App {
            var body: some Scene {
                Window("E", id: "e") { Text("E") }
                    .environment(\.isEnabled, false)
            }
        }

        #expect(entries(EnvApp()).first?.environment.isEnabled == false)
    }
}
