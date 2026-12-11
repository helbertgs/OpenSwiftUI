//
// GraphHostThreadTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Synchronization
import Testing

@MainActor
struct GraphHostThreadTests {
    private func makeHost(waker: LoopWaker? = nil) -> ViewGraph {
        ViewGraph(rootView: Color.red, size: Size3D(width: 10, height: 10), waker: waker)
    }

    @Test func `invalidate from another thread wakes the loop`() async {
        let posts = Atomic<Int>(0)
        let waker = LoopWaker { posts.add(1, ordering: .relaxed) }
        let host = makeHost(waker: waker)

        await Task.detached { host.invalidate() }.value

        let count = posts.load(ordering: .relaxed)
        #expect(count == 1)
        #expect(host.consumeInvalidation())
        #expect(!host.consumeInvalidation(), "consumed once")
    }

    @Test func `invalidate after the waker is closed does not post`() async {
        let posts = Atomic<Int>(0)
        let waker = LoopWaker { posts.add(1, ordering: .relaxed) }
        let host = makeHost(waker: waker)
        waker.close()

        await Task.detached { host.invalidate() }.value

        let count = posts.load(ordering: .relaxed)
        #expect(count == 0)
        #expect(host.consumeInvalidation(), "the request is still recorded")
    }

    @Test func `invalidate without A waker is safe`() {
        let host = makeHost()
        host.invalidate()
        #expect(host.consumeInvalidation())
    }

    @Test func `instantiate marks the host`() {
        let host = makeHost()
        host.instantiate()
        #expect(host.isInstantiated)
        #expect(host.isValid)
    }

    @Test func `set environment replaces the environment`() {
        let host = makeHost()
        var environment = EnvironmentValues()
        environment.displayScale = 2

        host.setEnvironment(environment)

        #expect(host.environment.displayScale == 2)
    }

    @Test func `async transactions run on flush`() {
        let host = makeHost()
        var ran = false

        let id = host.asyncTransaction(Transaction(), id: "t") { ran = true }

        #expect(!ran)
        #expect(host.hasPendingTransactions)
        #expect(id == 1)

        host.flushTransactions()

        #expect(ran)
        #expect(!host.hasPendingTransactions)
    }

    @Test func `run transaction runs now under the transaction`() {
        let host = makeHost()
        var transaction = Transaction()
        transaction[AnimationKey.self] = .none
        var wasEmpty: Bool?

        host.runTransaction(transaction, do: { wasEmpty = host.graph.currentTransaction.isEmpty }, id: nil)

        #expect(wasEmpty == false)
    }

    @Test func `set time moves the graph clock`() {
        let host = makeHost()
        host.setTime(3)
        #expect(host.graph.time == 3)
        #expect(host.data.time == 3)
    }
}
