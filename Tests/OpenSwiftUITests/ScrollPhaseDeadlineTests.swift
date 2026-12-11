//
// ScrollPhaseDeadlineTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("Scroll phase")
struct ScrollPhaseDeadlineTests {
    @MainActor
    final class Clock { var now = 50.0 }

    @MainActor
    final class Seen { var phases: [String] = [] }

    private func make(_ clock: Clock, _ seen: Seen) -> ViewGraph {
        let graph = ViewGraph(
            rootView: ScrollView {
                Color.red.frame(width: 100, height: 3000)
            }.onScrollPhaseChange { old, new in seen.phases.append("\(old)>\(new)") },
            size: Size3D(width: 800, height: 600),
        )
        graph.inputRouter.clock = { clock.now }
        return graph
    }

    private func wheel(_ graph: ViewGraph) {
        graph.send(.scroll(deltaX: 0, deltaY: -1, location: Point3D(x: 400, y: 300), time: 0, modifiers: []))
    }

    @Test func `the first wheel event starts interacting and the idle deadline is 0 point 15 seconds`() {
        let clock = Clock(), seen = Seen()
        let graph = make(clock, seen)
        #expect(graph.inputRouter.secondsUntilDeadline == nil)
        _ = graph.hitTestTree()
        wheel(graph)
        #expect(seen.phases == ["idle>interacting"])
        let seconds = graph.inputRouter.secondsUntilDeadline
        #expect(seconds != nil && abs(seconds! - 0.15) < 0.0001)
    }

    @Test func `more events push the deadline and do not repeat the start`() {
        let clock = Clock(), seen = Seen()
        let graph = make(clock, seen)
        wheel(graph)
        clock.now = 50.1
        wheel(graph)
        #expect(seen.phases == ["idle>interacting"])
        clock.now = 50.2
        graph.inputRouter.tick()
        #expect(seen.phases == ["idle>interacting"])
    }

    @Test func `a tick after the interval ends the scroll`() {
        let clock = Clock(), seen = Seen()
        let graph = make(clock, seen)
        wheel(graph)
        clock.now = 50.2
        graph.inputRouter.tick()
        #expect(seen.phases == ["idle>interacting", "interacting>idle"])
        #expect(graph.inputRouter.secondsUntilDeadline == nil)
    }

    @Test func `a wheel event that moves nothing does not start a phase`() {
        let clock = Clock(), seen = Seen()
        let graph = make(clock, seen)
        graph.send(.scroll(deltaX: 0, deltaY: 1, location: Point3D(x: 400, y: 300), time: 0, modifiers: []))
        #expect(seen.phases.isEmpty)
    }
}
