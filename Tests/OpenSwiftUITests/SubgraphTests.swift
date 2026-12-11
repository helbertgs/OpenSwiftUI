//
// SubgraphTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
struct SubgraphTests {
    @Test func `attributes created while current belong to the subgraph`() {
        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        let outside = graph.input(0)

        let inside = subgraph.apply { graph.input(1) }

        #expect(subgraph.indices == [inside.index])
        #expect(!subgraph.indices.contains(outside.index))
        #expect(subgraph.isValid)
    }

    @Test func `current subgraph is restored after apply`() {
        let graph = Graph()
        let outer = Subgraph(graph: graph)
        let inner = Subgraph(graph: graph, parent: outer)

        outer.apply {
            #expect(graph.currentSubgraph === outer)
            inner.apply { #expect(graph.currentSubgraph === inner) }
            #expect(graph.currentSubgraph === outer)
        }
        #expect(graph.currentSubgraph == nil)
    }

    @Test func `invalidate releases slots and bumps generation`() {
        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        let attribute = subgraph.apply { graph.input(1) }
        let generation = graph.generation(of: attribute.index)

        subgraph.invalidate()

        #expect(graph.isFree(attribute.index))
        #expect(graph.generation(of: attribute.index) == generation + 1)
        #expect(graph.liveCount == 0)
        #expect(!subgraph.isValid)
    }

    @Test func `freed index is reused with the new generation`() {
        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        let old = subgraph.apply { graph.input(1) }
        subgraph.invalidate()

        let reused = graph.input(2)

        #expect(reused.index == old.index)
        #expect(graph.generation(of: reused.index) == 1)
        #expect(graph.arena.count == 1, "the arena did not grow")
        #expect(reused.wrappedValue == 2)
    }

    @Test func `invalidating parent invalidates children`() {
        let graph = Graph()
        let parent = Subgraph(graph: graph)
        let child = Subgraph(graph: graph, parent: parent)
        let a = parent.apply { graph.input(1) }
        let b = child.apply { graph.input(2) }
        #expect(parent.children.count == 1)

        parent.invalidate()

        #expect(graph.isFree(a.index))
        #expect(graph.isFree(b.index))
        #expect(!child.isValid)
        #expect(parent.children.isEmpty)
    }

    @Test func `invalidating child leaves the parent alive`() {
        let graph = Graph()
        let parent = Subgraph(graph: graph)
        let child = Subgraph(graph: graph, parent: parent)
        let a = parent.apply { graph.input(1) }
        child.apply { _ = graph.input(2) }

        child.invalidate()

        #expect(!graph.isFree(a.index))
        #expect(parent.isValid)
        #expect(parent.children.isEmpty)
    }

    @Test func `invalidate is idempotent`() {
        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        subgraph.apply { _ = graph.input(1) }

        subgraph.invalidate()
        subgraph.invalidate()

        #expect(graph.liveCount == 0)
    }

    @Test func `dependents outside the subgraph are marked dirty`() {
        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        let source = subgraph.apply { graph.input(1) }
        let reader = graph.rule { source.wrappedValue }
        #expect(reader.wrappedValue == 1)
        #expect(!reader.isPending)

        subgraph.invalidate()

        #expect(reader.isPending)
    }
}
