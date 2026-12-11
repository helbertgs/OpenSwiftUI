//
// LoopTimeoutTests.swift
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
@Suite("Loop timeout")
struct LoopTimeoutTests {
    @Test func `the loop sleeps until an event when nothing waits`() {
        let rig = WindowManagerRig()
        let loop = WindowLoopCoordinator(platform: rig.platform)
        loop.runOnce()
        #expect(rig.system.calls.contains(.waitEvents(nil)))
    }

    @Test func `the loop wakes at the deadline when animation waits`() {
        let rig = WindowManagerRig()
        let loop = WindowLoopCoordinator(platform: rig.platform)
        loop.timeout = { 0.25 }
        loop.runOnce()
        #expect(rig.system.calls.contains(.waitEvents(0.25)))
    }

    @Test func `a host reports the time to its next deadline and sleeps when none is left`() {
        let host = _HostingView(rootView: Color.red, frame: Rect3D(origin: .zero, size: Size3D(width: 10, height: 10)))
        var now = 100.0
        host.clock = { now }
        #expect(host.secondsUntilNextUpdate == nil)

        let graph = host.viewGraph.graph
        let rule = graph.statefulRule(initial: 0) { context in
            if context.time < 5 { context.requestUpdate(at: 5) }
        }
        _ = rule.wrappedValue
        host.display()
        #expect(host.secondsUntilNextUpdate == 5)

        now = 102
        #expect(host.secondsUntilNextUpdate == 3)

        // Past the deadline the host is due: the loop asks for a frame, which runs the rule and clears the deadline.
        now = 110
        #expect(host.secondsUntilNextUpdate == 0)
        host.needsDisplay = false
        host.deadlineReached()
        #expect(host.needsDisplay)
        host.display()
        #expect(host.secondsUntilNextUpdate == nil)
    }

    @Test func `a host with no deadline is not woken by the loop`() {
        let host = _HostingView(rootView: Color.red, frame: Rect3D(origin: .zero, size: Size3D(width: 10, height: 10)))
        host.display()
        host.deadlineReached()
        #expect(!host.needsDisplay)
    }

    @Test func `the manager sleeps for the shortest deadline of its windows`() throws {
        let rig = WindowManagerRig()
        let graph = AppGraph(app: OneWindow())
        defer { withExtendedLifetime(graph) {} }
        let window = try #require(rig.manager.launch(graph.outputs.entries.wrappedValue).first)
        #expect(rig.manager.secondsUntilNextUpdate() == nil)
        #expect(rig.loop.timeout?() == nil)

        let host = try #require(window.contentView as? any ViewRendererHost)
        let rule = host.viewGraph.graph.statefulRule(initial: 0) { context in
            if context.time < 2 { context.requestUpdate(at: 2) }
        }
        _ = rule.wrappedValue
        #expect(rig.manager.secondsUntilNextUpdate() == 2)
        #expect(rig.loop.timeout?() == 2)
    }
}
