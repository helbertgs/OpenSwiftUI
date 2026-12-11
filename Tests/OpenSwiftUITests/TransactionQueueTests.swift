//
// TransactionQueueTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
struct TransactionQueueTests {
    @Test func `enqueued mutations do not run until update`() {
        let graph = Graph()
        let value = graph.input(0)

        graph.enqueue(Transaction()) { value.wrappedValue = 1 }

        #expect(value.wrappedValue == 0)
        #expect(graph.update())
        #expect(value.wrappedValue == 1)
    }

    @Test func `update applies in order`() {
        let graph = Graph()
        let value = graph.input(0)

        graph.enqueue(Transaction()) { value.wrappedValue = 1 }
        graph.enqueue(Transaction()) { value.wrappedValue = 2 }
        graph.update()

        #expect(value.wrappedValue == 2)
    }

    @Test func `update with an empty queue does nothing`() {
        let graph = Graph()
        #expect(!graph.update())
    }

    @Test func `each mutation sees its own transaction`() {
        let graph = Graph()
        var firstEmpty: Bool?
        var secondEmpty: Bool?
        var transaction = Transaction()
        transaction[AnimationKey.self] = .none

        graph.enqueue(Transaction()) { firstEmpty = graph.currentTransaction.isEmpty }
        graph.enqueue(transaction) { secondEmpty = graph.currentTransaction.isEmpty }
        graph.update()

        #expect(firstEmpty == true)
        #expect(secondEmpty == false)
        #expect(graph.currentTransaction.isEmpty, "restored after the update")
    }

    @Test func `enqueue wakes the host`() {
        let graph = Graph()
        var wakes = 0
        graph.onNeedsUpdate = { wakes += 1 }

        graph.enqueue(Transaction()) {}
        graph.enqueue(Transaction()) {}

        #expect(wakes == 2)
    }

    @Test func `queue is drained by update`() {
        let graph = Graph()
        graph.enqueue(Transaction()) {}
        graph.update()
        #expect(!graph.update())
    }
}
