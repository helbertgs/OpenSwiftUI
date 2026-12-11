//
// StatefulRuleTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
struct StatefulRuleTests {
    @Test func `keeps state between evaluations`() {
        let graph = Graph()
        let trigger = graph.input(0)
        let counter = graph.statefulRule(initial: 0) { context in
            _ = trigger.wrappedValue
            context.value += 1
        }
        #expect(counter.wrappedValue == 1)

        trigger.wrappedValue = 1
        #expect(counter.wrappedValue == 2)

        trigger.wrappedValue = 2
        #expect(counter.wrappedValue == 3)
    }

    @Test func `is initial only on the first evaluation`() {
        let graph = Graph()
        let trigger = graph.input(0)
        let flags = graph.statefulRule(initial: [Bool]()) { context in
            _ = trigger.wrappedValue
            context.value.append(context.isInitial)
        }
        _ = flags.wrappedValue
        trigger.wrappedValue = 1

        #expect(flags.wrappedValue == [true, false])
    }

    @Test func `changed value reports changes`() {
        let graph = Graph()
        let source = graph.input(1)
        let other = graph.input(0)
        let log = graph.statefulRule(initial: [Bool]()) { context in
            _ = other.wrappedValue
            context.value.append(context.changedValue(of: source).changed)
        }
        _ = log.wrappedValue // first read: changed
        other.wrappedValue = 1 // source unchanged
        _ = log.wrappedValue
        source.wrappedValue = 2 // source changed
        _ = log.wrappedValue

        #expect(log.wrappedValue == [true, false, true])
    }

    @Test func `reads the transaction of the mutation`() {
        let graph = Graph()
        let source = graph.input(0)
        var seen: [Bool] = []
        let rule = graph.statefulRule(initial: 0) { context in
            seen.append(context.transaction.isEmpty)
            context.value = source.wrappedValue
        }
        _ = rule.wrappedValue

        var transaction = Transaction()
        transaction[AnimationKey.self] = .none
        graph.perform(transaction) { source.wrappedValue = 1 }
        _ = rule.wrappedValue

        #expect(seen.count == 2)
    }
}
