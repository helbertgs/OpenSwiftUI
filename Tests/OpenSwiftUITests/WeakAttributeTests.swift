//
// WeakAttributeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
struct WeakAttributeTests {
    @Test func `empty weak attribute reads nil`() {
        let weak = WeakAttribute<Int>()
        #expect(weak.attribute == nil)
        #expect(weak.value == nil)
    }

    @Test func `resolves while the target is alive`() {
        let graph = Graph()
        let target = graph.input(5)
        let weak = WeakAttribute(target)

        #expect(weak.value == 5)
        #expect(weak.attribute?.index == target.index)
    }

    @Test func `becomes nil when the target subgraph is invalidated`() {
        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        let target = subgraph.apply { graph.input(5) }
        let weak = WeakAttribute(target)

        subgraph.invalidate()

        #expect(weak.attribute == nil)
        #expect(weak.value == nil)
    }

    @Test func `stays nil when the slot is reused`() {
        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        let target = subgraph.apply { graph.input(5) }
        let weak = WeakAttribute(target)
        subgraph.invalidate()

        let reused = graph.input(99)

        #expect(reused.index == target.index)
        #expect(weak.value == nil, "the generation changed, so the old reference does not see the new owner")
    }

    @Test func `reader is marked dirty and reads nil`() {
        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        let target = subgraph.apply { graph.input(5) }
        let weak = WeakAttribute(target)
        let reader = graph.rule { weak.value }
        #expect(reader.wrappedValue == 5)

        subgraph.invalidate()

        #expect(reader.isPending)
        #expect(reader.wrappedValue == nil)
    }

    @Test func `reader follows the target value`() {
        let graph = Graph()
        let target = graph.input(1)
        let weak = WeakAttribute(target)
        let reader = graph.rule { weak.value }
        #expect(reader.wrappedValue == 1)

        target.wrappedValue = 2

        #expect(reader.wrappedValue == 2)
    }
}
