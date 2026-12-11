//
// View+Transaction.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

/// Rewrites the transaction that flows down to its content.
@MainActor
public struct _TransactionModifier: ViewModifier {
    public typealias Body = Never

    var transform: (inout Transaction) -> Void

    public static func _makeView(
        modifier: _GraphValue<_TransactionModifier>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        let graph = inputs.graph
        let inherited = inputs.transaction
        let modifier = modifier.attribute(in: graph)
        var inputs = inputs
        inputs.transaction = graph.rule(name: "transaction") {
            var transaction = inherited.wrappedValue
            modifier.wrappedValue.transform(&transaction)
            return transaction
        }
        return body(_Graph(graph), inputs)
    }
}

/// Sets the animation of the transaction that flows down when `value` changes.
@MainActor
public struct _AnimationValueModifier<Value: Equatable>: ViewModifier {
    public typealias Body = Never

    var animation: Animation?
    var value: Value

    /// Remembers the value of the last evaluation: the animation applies only to the update in which `value` changed.
    private final class Memory {
        var previous: Value?
    }

    public static func _makeView(
        modifier: _GraphValue<_AnimationValueModifier<Value>>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        let graph = inputs.graph
        let inherited = inputs.transaction
        let modifier = modifier.attribute(in: graph)
        let memory = Memory()
        var inputs = inputs
        inputs.transaction = graph.rule(name: "transaction") {
            var transaction = inherited.wrappedValue
            let current = modifier.wrappedValue
            if let previous = memory.previous, previous != current.value, !transaction.disablesAnimations {
                transaction.animation = current.animation
            }
            memory.previous = current.value
            return transaction
        }
        return body(_Graph(graph), inputs)
    }
}

public extension View {
    /// Applies `transform` to the transaction that reaches this view and its content.
    func transaction(_ transform: @escaping (inout Transaction) -> Void) -> some View {
        modifier(_TransactionModifier(transform: transform))
    }

    /// Animates the changes of this view's content with `animation` when `value` changes.
    ///
    /// Pass `nil` to turn off the animation that comes from outside for those changes.
    func animation(_ animation: Animation?, value: some Equatable) -> some View {
        modifier(_AnimationValueModifier(animation: animation, value: value))
    }

    /// Applies `transform` to the transaction that reaches this view and its content when `value` changes.
    func transaction(
        value: some Equatable, _ transform: @escaping (inout Transaction) -> Void,
    ) -> some View {
        modifier(_TransactionValueModifier(value: value, transform: transform))
    }
}

/// Rewrites the transaction when `value` changes.
@MainActor
public struct _TransactionValueModifier<Value: Equatable>: ViewModifier {
    public typealias Body = Never

    var value: Value
    var transform: (inout Transaction) -> Void

    private final class Memory {
        var previous: Value?
    }

    public static func _makeView(
        modifier: _GraphValue<_TransactionValueModifier<Value>>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        let graph = inputs.graph
        let inherited = inputs.transaction
        let modifier = modifier.attribute(in: graph)
        let memory = Memory()
        var inputs = inputs
        inputs.transaction = graph.rule(name: "transaction") {
            var transaction = inherited.wrappedValue
            let current = modifier.wrappedValue
            if let previous = memory.previous, previous != current.value {
                current.transform(&transaction)
            }
            memory.previous = current.value
            return transaction
        }
        return body(_Graph(graph), inputs)
    }
}
