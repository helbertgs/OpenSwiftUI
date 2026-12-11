//
// IndirectAttributeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
struct IndirectAttributeTests {
    @Test func `reads the initial source`() {
        let graph = Graph()
        let indirect = IndirectAttribute(source: graph.input(1))
        #expect(indirect.value == 1)
    }

    @Test func `follows changes of the source`() {
        let graph = Graph()
        let source = graph.input(1)
        let indirect = IndirectAttribute(source: source)
        #expect(indirect.value == 1)

        source.wrappedValue = 2

        #expect(indirect.value == 2)
    }

    @Test func `repointing marks readers dirty and redirects them`() {
        let graph = Graph()
        let a = graph.input(1)
        let b = graph.input(100)
        let indirect = IndirectAttribute(source: a)
        let target = indirect.attribute
        let reader = graph.rule { target.wrappedValue + 1 }
        #expect(reader.wrappedValue == 2)

        indirect.set(source: b)

        #expect(reader.isPending)
        #expect(reader.wrappedValue == 101)
        // The old source no longer drives the reader.
        a.wrappedValue = 5
        #expect(reader.wrappedValue == 101)
        b.wrappedValue = 200
        #expect(reader.wrappedValue == 201)
    }

    @Test func `reset goes back to the initial source`() {
        let graph = Graph()
        let a = graph.input(1)
        let b = graph.input(2)
        let indirect = IndirectAttribute(source: a)
        indirect.set(source: b)
        #expect(indirect.value == 2)

        indirect.reset()

        #expect(indirect.value == 1)
        #expect(indirect.source.index == a.index)
    }

    @Test func `copies share the source`() {
        let graph = Graph()
        let a = graph.input(1)
        let b = graph.input(2)
        let indirect = IndirectAttribute(source: a)
        let copy = indirect

        copy.set(source: b)

        #expect(indirect.value == 2)
    }
}
