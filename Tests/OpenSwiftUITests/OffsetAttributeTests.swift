//
// OffsetAttributeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

private struct Pair: Equatable {
    var first: Int
    var second: String
}

@MainActor
struct OffsetAttributeTests {
    @Test func `projects the member`() {
        let graph = Graph()
        let parent = graph.input(Pair(first: 1, second: "a"))

        #expect(parent.offset(\.first).wrappedValue == 1)
        #expect(parent.offset(\.second).wrappedValue == "a")
    }

    @Test func `projection is cached per key path`() {
        let graph = Graph()
        let parent = graph.input(Pair(first: 1, second: "a"))

        let a = parent.offset(\.first)
        let count = graph.arena.count
        let b = parent.offset(\.first)

        #expect(a.index == b.index)
        #expect(graph.arena.count == count, "no new rule is created")
        #expect(parent.offset(\.second).index != a.index)
    }

    @Test func `different parents do not share the cache`() {
        let graph = Graph()
        let p1 = graph.input(Pair(first: 1, second: "a"))
        let p2 = graph.input(Pair(first: 2, second: "b"))

        #expect(p1.offset(\.first).index != p2.offset(\.first).index)
        #expect(p2.offset(\.first).wrappedValue == 2)
    }

    @Test func `projection follows the parent`() {
        let graph = Graph()
        let parent = graph.input(Pair(first: 1, second: "a"))
        let first = parent.offset(\.first)
        #expect(first.wrappedValue == 1)

        parent.wrappedValue = Pair(first: 9, second: "a")

        #expect(first.wrappedValue == 9)
    }

    @Test func `released projection is rebuilt`() {
        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        let parent = graph.input(Pair(first: 1, second: "a"))
        _ = subgraph.apply { parent.offset(\.first) }
        subgraph.invalidate()

        let again = parent.offset(\.first)

        #expect(again.wrappedValue == 1)
    }

    @Test func `graph value subscript uses the cache`() {
        let graph = Graph()
        let value = _GraphValue(attribute: graph.input(Pair(first: 1, second: "a")))

        #expect(value[\.first].projectedValue.index == value[\.first].projectedValue.index)
    }
}
