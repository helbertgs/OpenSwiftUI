//
// GraphInvalidationTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
struct GraphInvalidationTests {
    @Test func `write marks dependents dirty synchronously`() {
        let graph = Graph()
        let source = graph.input(1)
        let doubled = graph.rule { source.wrappedValue * 2 }
        #expect(doubled.wrappedValue == 2)
        #expect(!doubled.isPending)

        source.wrappedValue = 2

        #expect(doubled.isPending)
    }

    @Test func `read after write sees new value`() {
        let graph = Graph()
        let source = graph.input(1)
        let doubled = graph.rule { source.wrappedValue * 2 }
        #expect(doubled.wrappedValue == 2)

        source.wrappedValue = 5

        #expect(doubled.wrappedValue == 10)
        #expect(!doubled.isPending)
    }

    @Test func `equal value does not reevaluate`() {
        let graph = Graph()
        let source = graph.input(1)
        var evaluations = 0
        let derived = graph.rule { evaluations += 1; return source.wrappedValue }
        _ = derived.wrappedValue

        source.wrappedValue = 1

        #expect(!derived.isPending)
        _ = derived.wrappedValue
        #expect(evaluations == 1)
    }

    @Test func `equal value does not wake the loop`() {
        let graph = Graph()
        let source = graph.input(1)
        var wakes = 0
        graph.onNeedsUpdate = { wakes += 1 }

        source.wrappedValue = 1
        #expect(wakes == 0)
        source.wrappedValue = 2
        #expect(wakes == 1)
    }

    @Test func `different value reevaluates once`() {
        let graph = Graph()
        let source = graph.input(1)
        var evaluations = 0
        let derived = graph.rule { evaluations += 1; return source.wrappedValue }
        _ = derived.wrappedValue

        source.wrappedValue = 2
        _ = derived.wrappedValue
        _ = derived.wrappedValue

        #expect(evaluations == 2)
    }
}
