//
// GraphValueTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

private struct Pair: Equatable {
    var first: Int
    var second: String
}

private struct Nested: Equatable {
    var pair: Pair
}

@MainActor
struct GraphValueTests {
    @Test func `projection reads the member`() {
        let graph = Graph()
        let value = _GraphValue(attribute: graph.input(Pair(first: 1, second: "a")))

        #expect(value[\.first].wrappedValue == 1)
        #expect(value[\.second].wrappedValue == "a")
    }

    @Test func `projection follows the parent`() {
        let graph = Graph()
        let parent = graph.input(Pair(first: 1, second: "a"))
        let first = _GraphValue(attribute: parent)[\.first].projectedValue

        // The first read registers the dependency edges.
        #expect(first.wrappedValue == 1)

        parent.wrappedValue = Pair(first: 2, second: "a")
        graph.flushPendingChanges()

        #expect(first.wrappedValue == 2, "A projection must follow its parent instead of freezing the value")
    }

    @Test func `nested projection follows the root`() {
        let graph = Graph()
        let root = graph.input(Nested(pair: Pair(first: 1, second: "a")))
        let first = _GraphValue(attribute: root)[\.pair][\.first].projectedValue

        #expect(first.wrappedValue == 1)

        root.wrappedValue = Nested(pair: Pair(first: 5, second: "a"))
        graph.flushPendingChanges()

        #expect(first.wrappedValue == 5)
    }

    @Test func `projection of A constant is read eagerly`() {
        let value = _GraphValue(value: Pair(first: 7, second: "z"))

        #expect(value[\.first].wrappedValue == 7)
        #expect(value[\.second].wrappedValue == "z")
    }
}
