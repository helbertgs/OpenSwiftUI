//
// GraphTimeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
struct GraphTimeTests {
    @Test func `clock starts at zero and advances`() {
        let graph = Graph()
        #expect(graph.time == 0)
        graph.setTime(1.5)
        #expect(graph.time == 1.5)
    }

    @Test func `rules that read the clock are reevaluated`() {
        let graph = Graph()
        let clock = graph.statefulRule(initial: 0.0) { context in context.value = context.time }
        #expect(clock.wrappedValue == 0)

        graph.setTime(2)

        #expect(clock.isPending)
        #expect(clock.wrappedValue == 2)
    }

    @Test func `next update is the earliest deadline`() {
        let graph = Graph()
        #expect(graph.nextUpdate == nil)
        let a = graph.statefulRule(initial: 0) { context in context.requestUpdate(at: 5) }
        let b = graph.statefulRule(initial: 0) { context in context.requestUpdate(at: 3) }
        _ = a.wrappedValue
        _ = b.wrappedValue

        #expect(graph.nextUpdate == 3)
    }

    @Test func `reached deadline makes the rule run again`() {
        let graph = Graph()
        var runs = 0
        let rule = graph.statefulRule(initial: 0) { context in
            runs += 1
            if context.time < 1 { context.requestUpdate(at: 1) }
        }
        _ = rule.wrappedValue
        #expect(runs == 1)
        #expect(graph.nextUpdate == 1)

        graph.setTime(1)
        _ = rule.wrappedValue

        #expect(runs == 2)
        #expect(graph.nextUpdate == nil, "the rule stopped asking")
    }

    @Test func `setting the same time is A no op`() {
        let graph = Graph()
        var wakes = 0
        graph.onNeedsUpdate = { wakes += 1 }
        graph.setTime(0)
        #expect(wakes == 0)
    }

    @Test func `released rules lose their deadline`() {
        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        let rule = subgraph.apply { graph.statefulRule(initial: 0) { context in context.requestUpdate(at: 9) } }
        _ = rule.wrappedValue
        #expect(graph.nextUpdate == 9)

        subgraph.invalidate()

        #expect(graph.nextUpdate == nil)
    }
}
