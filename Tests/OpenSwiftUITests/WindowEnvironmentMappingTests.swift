//
// WindowEnvironmentMappingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

private struct OneWindow: App {
    var body: some Scene {
        Window("Main", id: "main") { Color.red.frame(width: 200, height: 100) }
    }
}

@MainActor
func environment(of window: _Window) -> EnvironmentValues? {
    (window.contentView as? any ViewRendererHost)?.viewGraph.data.environment
}

@MainActor
@Suite("Window state to environment")
struct WindowEnvironmentMappingTests {
    private func open() throws -> (WindowManagerRig, AppGraph, _Window) {
        let rig = WindowManagerRig()
        let graph = AppGraph(app: OneWindow())
        let window = try #require(rig.manager.launch(graph.outputs.entries.wrappedValue).first)
        rig.manager.commitStates()
        return (rig, graph, window)
    }

    @Test func `focus maps to the active keys`() throws {
        let (rig, graph, window) = try open()
        defer { withExtendedLifetime(graph) {} }
        #expect(environment(of: window)?.appearsActive == false)
        #expect(environment(of: window)?.controlActiveState == .active)

        rig.system.fire(.focusChanged(true), for: window.handle)
        rig.manager.commitStates()
        let focused = try #require(environment(of: window))
        #expect(focused.appearsActive && focused.windowAppearsActive && focused.windowAppearsFocused)
        #expect(focused.controlActiveState == .key)
        #expect(focused.scenePhase == .active)
    }

    @Test func `minimizing makes the window inactive and the scene background`() throws {
        let (rig, graph, window) = try open()
        defer { withExtendedLifetime(graph) {} }
        rig.system.fire(.focusChanged(true), for: window.handle)
        rig.system.fire(.miniaturizedChanged(true), for: window.handle)
        rig.manager.commitStates()
        let environment = try #require(environment(of: window))
        #expect(!environment.appearsActive)
        #expect(environment.controlActiveState == .inactive)
        #expect(environment.scenePhase == .background)
    }

    @Test func `size and scale map to window size display scale and pixel length`() throws {
        let (rig, graph, window) = try open()
        defer { withExtendedLifetime(graph) {} }
        rig.system.fire(.resized(width: 640, height: 480), for: window.handle)
        rig.system.fire(.contentScaleChanged(2), for: window.handle)
        rig.manager.commitStates()
        let environment = try #require(environment(of: window))
        #expect(environment.windowSize == Size3D(width: 640, height: 480))
        #expect(environment.displayScale == 2)
        #expect(environment.pixelLength == 0.5)
    }

    @Test func `four callbacks produce one environment write`() throws {
        let (rig, graph, window) = try open()
        defer { withExtendedLifetime(graph) {} }
        let before = rig.manager.commitCount
        rig.system.fire(.resized(width: 300, height: 200), for: window.handle)
        rig.system.fire(.framebufferResized(width: 300, height: 200), for: window.handle)
        rig.system.fire(.contentScaleChanged(1.5), for: window.handle)
        rig.system.fire(.moved(x: 4, y: 5), for: window.handle)
        rig.manager.commitStates()
        #expect(rig.manager.commitCount == before + 1)
        // Nothing changed since: the next wake-up writes nothing.
        rig.manager.commitStates()
        #expect(rig.manager.commitCount == before + 1)
    }

    @Test func `the loop commits once per wake up`() throws {
        let (rig, graph, window) = try open()
        defer { withExtendedLifetime(graph) {} }
        let before = rig.manager.commitCount
        rig.system.fire(.focusChanged(true), for: window.handle)
        // The manager installed itself as the loop's wake-up hook (the loop itself is not run: it would draw).
        let wake = try #require(rig.loop.onWakeUp)
        wake()
        #expect(rig.manager.commitCount == before + 1)
        #expect(environment(of: window)?.appearsActive == true)
    }
}
