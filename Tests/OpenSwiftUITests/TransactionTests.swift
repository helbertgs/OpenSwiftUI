//
// TransactionTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Reports the transaction that reaches it as its size: width 1 when it has an animation, height 1 when animations are disabled.
private struct TransactionProbe: View {
    typealias Body = Never
    static func _makeView(view _: _GraphValue<TransactionProbe>, inputs: _ViewInputs) -> _ViewOutputs {
        .makePrimitive(
            name: "TransactionProbe", inputs: inputs,
            layoutComputer: {
                let transaction = inputs.transaction.wrappedValue
                return .fixed(Size3D(width: transaction.animation == nil ? 0 : 1, height: transaction.disablesAnimations ? 1 : 0))
            },
            draw: { [] },
        )
    }
}

private struct Toggled: View {
    var flag: Bool
    var body: some View {
        TransactionProbe().animation(.default, value: flag)
    }
}

@MainActor
@Suite("Transaction")
struct TransactionTests {
    @Test func `the standard values start off and round trip`() {
        var transaction = Transaction()
        #expect(transaction.animation == nil)
        #expect(!transaction.disablesAnimations && !transaction.isContinuous && !transaction.tracksVelocity)

        transaction.animation = .default
        transaction.disablesAnimations = true
        transaction.isContinuous = true
        transaction.tracksVelocity = true
        #expect(transaction.animation != nil)
        #expect(transaction.disablesAnimations && transaction.isContinuous && transaction.tracksVelocity)
    }

    @Test func `init with animation sets it`() {
        #expect(Transaction(animation: .default).animation != nil)
        #expect(Transaction(animation: nil).animation == nil)
    }

    @Test func `a custom key still works`() {
        struct Marker: TransactionKey { static let defaultValue = 0 }
        var transaction = Transaction()
        transaction[Marker.self] = 3
        #expect(transaction[Marker.self] == 3)
    }

    @Test func `the transaction modifier rewrites what reaches the content`() {
        let graph = ViewGraph(rootView: TransactionProbe().transaction { $0.animation = .default; $0.disablesAnimations = true })
        #expect(graph.sizeThatFits(.zero) == Size3D(width: 1, height: 1))
    }

    @Test func `without A modifier nothing reaches the content`() {
        let graph = ViewGraph(rootView: TransactionProbe())
        #expect(graph.sizeThatFits(.zero) == .zero)
    }

    @Test func `animation value applies only when the value changes`() {
        let graph = ViewGraph(rootView: Toggled(flag: false))
        #expect(graph.sizeThatFits(.zero) == .zero)

        graph.setRootView(Toggled(flag: true))
        #expect(graph.sizeThatFits(.zero).width == 1)

        graph.setRootView(Toggled(flag: true))
        #expect(graph.sizeThatFits(.zero).width == 0)
    }

    @Test func `transaction value runs only when the value changes`() {
        struct Host: View {
            var n: Int
            var body: some View { TransactionProbe().transaction(value: n) { $0.disablesAnimations = true } }
        }
        let graph = ViewGraph(rootView: Host(n: 0))
        #expect(graph.sizeThatFits(.zero).height == 0)
        graph.setRootView(Host(n: 1))
        #expect(graph.sizeThatFits(.zero).height == 1)
    }

    @Test func `disables animations wins over the animation value modifier`() {
        let graph = ViewGraph(rootView: Toggled(flag: false).transaction { $0.disablesAnimations = true })
        _ = graph.sizeThatFits(.zero)
        graph.setRootView(Toggled(flag: true).transaction { $0.disablesAnimations = true })
        #expect(graph.sizeThatFits(.zero).width == 0)
    }
}
