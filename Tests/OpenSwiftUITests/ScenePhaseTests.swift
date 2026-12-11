//
// ScenePhaseTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

private struct TwoWindowGroup: App {
    var body: some Scene {
        WindowGroup(id: "g") { Color.red.frame(width: 100, height: 100) }
    }
}

@Suite("Scene phase")
struct ScenePhaseTests {
    private func state(focused: Bool = false, minimized: Bool = false) -> WindowState {
        var state = WindowState()
        state.isFocused = focused
        state.isMiniaturized = minimized
        return state
    }

    @Test func `active when any window has focus`() {
        #expect(WindowState.scenePhase(of: [state(), state(focused: true)]) == .active)
    }

    @Test func `inactive when windows are shown and none has focus`() {
        #expect(WindowState.scenePhase(of: [state(), state(minimized: true)]) == .inactive)
    }

    @Test func `background when no window is shown`() {
        #expect(WindowState.scenePhase(of: [state(minimized: true)]) == .background)
        #expect(WindowState.scenePhase(of: []) == .background)
    }

    @MainActor
    @Test func `the scene aggregates its windows and reaches the ones that did not change`() throws {
        let rig = WindowManagerRig()
        let graph = AppGraph(app: TwoWindowGroup())
        defer { withExtendedLifetime(graph) {} }
        let entry = graph.outputs.entries.wrappedValue[0]
        let first = try #require(rig.manager.open(entry))
        let second = try #require(rig.manager.open(entry))
        rig.manager.commitStates()
        #expect(environment(of: second)?.scenePhase == .inactive)

        rig.system.fire(.focusChanged(true), for: first.handle)
        rig.manager.commitStates()
        #expect(environment(of: first)?.scenePhase == .active)
        #expect(environment(of: second)?.scenePhase == .active)
        // The second window does not have focus itself.
        #expect(environment(of: second)?.appearsActive == false)
    }
}
