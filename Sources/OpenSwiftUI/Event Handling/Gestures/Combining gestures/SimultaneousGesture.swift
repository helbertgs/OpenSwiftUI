//
// SimultaneousGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A gesture containing two gestures that can happen at the same time with
/// neither of them preceding the other.
///
/// A simultaneous gesture is a container-event handler that evaluates its two
/// child gestures at the same time. Its value is a struct with two optional
/// values, each representing the phases of one of the two gestures.
public struct SimultaneousGesture<First, Second> : Gesture, ~Sendable where First : Gesture, Second : Gesture {

    /// The value of a simultaneous gesture that indicates which of its two
    /// gestures receives events.
    public struct Value {

        /// The value of the first gesture.
        public var first: First.Value?

        /// The value of the second gesture.
        public var second: Second.Value?
    }

    /// The first of two gestures that can happen simultaneously.
    public var first: First

    /// The second of two gestures that can happen simultaneously.
    public var second: Second

    /// Creates a gesture with two gestures that can receive updates or succeed
    /// independently of each other.
    ///
    /// - Parameters:
    ///   - first: The first of two gestures that can happen simultaneously.
    ///   - second: The second of two gestures that can happen simultaneously.
    public init(_ first: First, _ second: Second) {
        self.first = first
        self.second = second
    }

    /// The type of gesture representing the body of `Self`.
    public typealias Body = Never

    public static func _makeGesture(gesture: SimultaneousGesture<First, Second>, inputs: _GestureInputs) -> _GestureOutputs<Value> {
        let a = First._makeGesture(gesture: gesture.first, inputs: inputs).node
        let b = Second._makeGesture(gesture: gesture.second, inputs: inputs).node
        let slot = inputs.slots.allocate() // which of the two ended or failed: bit 0 and bit 1
        return _GestureOutputs(GestureNode(
            run: { event, store in
                var done = store.values[slot] as? Int ?? 0
                var value = Value()
                var live = false, ended = false
                if done & 1 == 0 {
                    switch a.run(event, store) {
                    case let .active(v), let .pending(v): value.first = v; live = true
                    case let .ended(v): value.first = v; done |= 1; ended = true
                    case .failed: done |= 1
                    case .possible: live = live || false
                    }
                }
                if done & 2 == 0 {
                    switch b.run(event, store) {
                    case let .active(v), let .pending(v): value.second = v; live = true
                    case let .ended(v): value.second = v; done |= 2; ended = true
                    case .failed: done |= 2
                    case .possible: break
                    }
                }
                store.values[slot] = done == 3 ? nil : done
                if done == 3 { return ended ? .ended(value) : .failed }
                return live || ended ? .active(value) : .possible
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

extension SimultaneousGesture.Value : Sendable where First.Value : Sendable, Second.Value : Sendable {
}

extension SimultaneousGesture.Value : Equatable where First.Value : Equatable, Second.Value : Equatable {
}

extension SimultaneousGesture.Value : Hashable where First.Value : Hashable, Second.Value : Hashable {
}
