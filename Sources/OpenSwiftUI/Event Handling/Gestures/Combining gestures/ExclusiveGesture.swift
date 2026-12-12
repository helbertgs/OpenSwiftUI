//
// ExclusiveGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A gesture that consists of two gestures where only one of them can succeed.
///
/// The `ExclusiveGesture` gives precedence to its first gesture.
@MainActor
public struct ExclusiveGesture<First, Second> : Gesture, Sendable where First : Gesture, Second : Gesture {

    /// The value of an exclusive gesture that indicates which of two gestures
    /// succeeded.
    public enum Value {

        /// The first of two gestures succeeded.
        case first(First.Value)

        /// The second of two gestures succeeded.
        case second(Second.Value)
    }

    /// The first of two gestures.
    public var first: First

    /// The second of two gestures.
    public var second: Second

    /// Creates a gesture from two gestures where only one of them succeeds.
    ///
    /// - Parameters:
    ///   - first: The first of two gestures. This gesture has precedence over
    ///     the other gesture.
    ///   - second: The second of two gestures.
    public init(_ first: First, _ second: Second) {
        self.first = first
        self.second = second
    }

    /// The type of gesture representing the body of `Self`.
    public typealias Body = Never

    public static func _makeGesture(gesture: ExclusiveGesture<First, Second>, inputs: _GestureInputs) -> _GestureOutputs<Value> {
        let a = First._makeGesture(gesture: gesture.first, inputs: inputs).node
        let b = Second._makeGesture(gesture: gesture.second, inputs: inputs).node
        let slot = inputs.slots.allocate() // 1: the first won, 2: the second won, 4: the first failed, 8: the second failed
        return _GestureOutputs(GestureNode(
            run: { event, store in
                var flags = store.values[slot] as? Int ?? 0
                defer { store.values[slot] = flags }
                if flags & 2 == 0, flags & 4 == 0 {
                    let status = a.run(event, store)
                    switch status {
                    case let .active(v): flags |= 1; b.reset(store); return .active(.first(v))
                    case let .ended(v): flags = 0; b.reset(store); return .ended(.first(v))
                    case let .pending(v): return .pending(.first(v))
                    case .failed: flags |= 4
                    case .possible: break
                    }
                }
                if flags & 1 == 0, flags & 8 == 0 {
                    switch b.run(event, store) {
                    case let .active(v): flags |= 2; a.reset(store); return .active(.second(v))
                    case let .ended(v): flags = 0; a.reset(store); return .ended(.second(v))
                    case let .pending(v): return .pending(.second(v))
                    case .failed: flags |= 8
                    case .possible: break
                    }
                }
                if flags & 12 == 12 { flags = 0; return .failed }
                return .possible
            },
            deadline: { store in
                [a.deadline(store), b.deadline(store)].compactMap(\.self).min()
            },
            reset: { store in
                store.values[slot] = nil
                a.reset(store)
                b.reset(store)
            },
        ))
    }
}

extension ExclusiveGesture.Value : Sendable where First.Value : Sendable, Second.Value : Sendable {
}

extension ExclusiveGesture.Value : Equatable where First.Value : Equatable, Second.Value : Equatable {
}