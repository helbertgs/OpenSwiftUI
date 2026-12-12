//
// GestureStateGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A gesture that updates the state provided by a gesture's updating callback.
///
/// A gesture's ``Gesture/updating(_:body:)`` callback returns a
/// `GestureStateGesture` instance for updating a transient state property
/// that's annotated with the ``GestureState`` property wrapper.
@MainActor
public struct GestureStateGesture<Base, State> : Gesture, Sendable where Base : Gesture {

    /// The type representing the gesture's value.
    public typealias Value = Base.Value

    /// The originating gesture.
    public let base: Base

    /// A value that changes as the user performs the gesture.
    public let state: GestureState<State>

    /// The updating gesture containing the originating gesture's value, the
    /// updated state of the gesture, and a transaction.
    public let body: (GestureStateGesture<Base, State>.Value, inout State, inout Transaction) -> Void

    /// Creates a new gesture that's the result of an ongoing gesture.
    ///
    /// - Parameters:
    ///   - base: The originating gesture.
    ///   - state: The wrapped value of a ``GestureState`` property.
    ///   - body: The callback that SwiftUI invokes as the gesture's value
    ///     changes.
    init(base: Base, state: GestureState<State>, body: @escaping (GestureStateGesture<Base, State>.Value, inout State, inout Transaction) -> Void) {
        self.base = base
        self.body = body
        self.state = state
    }

    /// The type of gesture representing the body of `Self`.
    public typealias Body = Never

    public static func _makeGesture(gesture: GestureStateGesture<Base, State>, inputs: _GestureInputs) -> _GestureOutputs<Base.Value> {
        let base = Base._makeGesture(gesture: gesture.base, inputs: inputs).node
        let state = gesture.state
        return _GestureOutputs(GestureNode(
            run: { event, store in
                let status = base.run(event, store)
                switch status {
                case let .pending(value), let .active(value):
                    var current = state.wrappedValue
                    var transaction = Transaction()
                    transaction.isContinuous = true
                    gesture.body(value, &current, &transaction)
                    state.set(current, transaction: transaction)
                case .ended, .failed:
                    // The state goes back to its initial value in the transaction of the last event (ADR 0003, section 5).
                    state.reset()
                case .possible:
                    break
                }
                return status
            },
            deadline: base.deadline,
            reset: { store in
                state.reset()
                base.reset(store)
            },
        ))
    }
}
