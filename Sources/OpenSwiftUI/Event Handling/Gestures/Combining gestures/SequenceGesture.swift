//
// SequenceGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A gesture that's a sequence of two gestures.
///
/// Read <doc:Composing-SwiftUI-Gestures> to learn how you can create a sequence
/// of two gestures.
@MainActor
public struct SequenceGesture<First, Second> : Gesture where First : Gesture, Second : Gesture {

    /// The value of a sequence gesture that helps to detect whether the first
    /// gesture succeeded, so the second gesture can start.
    public enum Value {

        /// The first gesture hasn't ended.
        case first(First.Value)

        /// The first gesture has ended.
        case second(First.Value, Second.Value?)
    }

    private struct State { var firstValue: First.Value? }

    /// The first gesture in a sequence of two gestures.
    public var first: First

    /// The second gesture in a sequence of two gestures.
    public var second: Second

    /// Creates a sequence gesture with two gestures.
    ///
    /// - Parameters:
    ///   - first: The first gesture of the sequence.
    ///   - second: The second gesture of the sequence.
    public init(_ first: First, _ second: Second) {
        self.first = first
        self.second = second
    }

    /// The type of gesture representing the body of `Self`.
    public typealias Body = Never

    public static func _makeGesture(gesture: SequenceGesture<First, Second>, inputs: _GestureInputs) -> _GestureOutputs<Value> {
        let a = First._makeGesture(gesture: gesture.first, inputs: inputs).node
        let b = Second._makeGesture(gesture: gesture.second, inputs: inputs).node
        let slot = inputs.slots.allocate()
        return _GestureOutputs(GestureNode(
            run: { event, store in
                guard let state = store.values[slot] as? State, let firstValue = state.firstValue else {
                    switch a.run(event, store) {
                    case let .ended(value):
                        store.values[slot] = State(firstValue: value)
                        return .pending(.second(value, nil))
                    case let .active(value), let .pending(value): return .pending(.first(value))
                    case .possible: return .possible
                    case .failed: return .failed
                    }
                }
                switch b.run(event, store) {
                case .possible: return .pending(.second(firstValue, nil))
                case let .pending(value): return .pending(.second(firstValue, value))
                case let .active(value): return .active(.second(firstValue, value))
                case let .ended(value): store.values[slot] = nil; return .ended(.second(firstValue, value))
                case .failed: store.values[slot] = nil; return .failed
                }
            },
            deadline: { store in
                (store.values[slot] as? State)?.firstValue == nil ? a.deadline(store) : b.deadline(store)
            },
            reset: { store in
                // What the first gesture yielded survives the reset a new press makes: it is what the second one waits for.
                a.reset(store)
                b.reset(store)
            },
        ))
    }
}

extension SequenceGesture.Value : Sendable where First.Value : Sendable, Second.Value : Sendable {
}

extension SequenceGesture.Value : Equatable where First.Value : Equatable, Second.Value : Equatable {
}
