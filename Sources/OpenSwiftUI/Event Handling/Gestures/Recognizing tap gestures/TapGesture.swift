//
// TapGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A gesture that recognizes one or more taps.
///
/// To recognize a tap gesture on a view, create and configure the gesture, and
/// then add it to the view using the ``View/gesture(_:including:)`` modifier.
/// The following code adds a tap gesture to a ``Circle`` that toggles the color
/// of the circle:
///
///     struct TapGestureView: View {
///         @State private var tapped = false
///
///         var tap: some Gesture {
///             TapGesture(count: 1)
///                 .onEnded { _ in self.tapped = !self.tapped }
///         }
///
///         var body: some View {
///             Circle()
///                 .fill(self.tapped ? Color.blue : Color.red)
///                 .frame(width: 100, height: 100, alignment: .center)
///                 .gesture(tap)
///         }
///     }
@MainActor
public struct TapGesture : Gesture, Sendable {

    /// The required number of tap events.
    public var count: Int

    /// A set of input kinds that this gesture recognizes.
    public var inputKinds: GestureInputKinds

    /// Creates a tap gesture with the number of required taps.
    ///
    /// - Parameter count: The required number of taps to complete the tap
    ///   gesture.
    public init(count: Int = 1) {
        self.count = max(count, 1)
        self.inputKinds = .all
    }

    /// The type of gesture representing the body of `Self`.
    public typealias Body = Never

    /// The type representing the gesture's value.
    public typealias Value = Void

    public static func _makeGesture(gesture: TapGesture, inputs: _GestureInputs) -> _GestureOutputs<Void> {
        let slot = inputs.slots.allocate()
        let count = gesture.count
        return _GestureOutputs(GestureNode(
            run: { event, store in
                var state = store.values[slot] as? State ?? State()
                defer { store.values[slot] = state }
                switch event.kind {
                case .down:
                    state.pressed = true
                    return .possible
                case .move:
                    if !event.isInside { state.pressed = false; state.taps = 0; return .failed }
                    return .possible
                case .up:
                    guard state.pressed, event.isInside else { state = State(); return .failed }
                    state.pressed = false
                    state.taps = event.time - state.lastTime <= InputRouter.multipleTapInterval ? state.taps + 1 : 1
                    state.lastTime = event.time
                    if state.taps >= count { state = State(); return .ended(()) }
                    return .possible
                case .cancel:
                    state = State()
                    return .failed
                case .tick:
                    return .possible
                }
            },
            reset: { store in
                // The count of taps lives on between presses; only the press itself is forgotten.
                if var state = store.values[slot] as? State { state.pressed = false; store.values[slot] = state }
            },
        ))
    }
}

extension TapGesture {

    /// Creates a tap gesture with the number of required taps and the
    /// input kinds the gesture recognizes.
    ///
    /// - Parameters:
    ///   - count: The required number of taps to complete the tap
    ///     gesture.
    ///   - inputKinds: A set of input kinds that this gesture recognizes.
    ///     If not specified, the gesture will recognize all applicable input
    ///     kinds that a person can use to perform it.
    public init(count: Int = 1, inputKinds: GestureInputKinds = .all) {
        self.count = count
        self.inputKinds = inputKinds
    }
}

extension TapGesture {

    private struct State {
        var pressed = false
        var taps = 0
        var lastTime = -Double.infinity
    }
}