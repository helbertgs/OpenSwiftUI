//
// GraphLifetimeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
struct GraphLifetimeTests {
    @Test func `graph is deallocated when released`() {
        weak var weakGraph: Graph?
        do {
            let graph = Graph()
            weakGraph = graph
            let source = graph.input(1)
            let derived = graph.rule { source.wrappedValue + 1 }
            #expect(derived.wrappedValue == 2)
        }
        #expect(weakGraph == nil)
    }

    @Test func `graph with retained attributes is still released`() {
        weak var weakGraph: Graph?
        var kept: Attribute<Int>?
        do {
            let graph = Graph()
            weakGraph = graph
            kept = graph.input(7)
        }
        #expect(weakGraph == nil)
        #expect(kept != nil)
    }

    @Test func `graph host graph is stable`() {
        let host = ViewGraph(rootView: Color.red, size: Size3D(width: 10, height: 10))
        #expect(host.graph === host.graph)
    }
}
