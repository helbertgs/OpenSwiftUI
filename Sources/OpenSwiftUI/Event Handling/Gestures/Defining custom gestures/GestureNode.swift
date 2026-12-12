//
// GestureNode.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The state machine of a gesture. It keeps no state itself: the state is in the ``GestureStore`` of the target.
@MainActor
final class GestureNode<Value> {

    /// The function that processes an input event and returns the gesture's status.
    let run: (GestureEvent, GestureStore) -> GestureStatus<Value>

    /// The function that returns the gesture's deadline, if any.
    let deadline: (GestureStore) -> Double?
    
    /// The function that resets the gesture's state.
    let reset: (GestureStore) -> Void

    init(
        run: @escaping (GestureEvent, GestureStore) -> GestureStatus<Value>,
        deadline: @escaping (GestureStore) -> Double? = { _ in nil },
        reset: @escaping (GestureStore) -> Void = { _ in },
    ) {
        self.run = run
        self.deadline = deadline
        self.reset = reset
    }
}