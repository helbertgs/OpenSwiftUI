//
// LongPressGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A gesture that succeeds when the user performs a long press.
///
/// To recognize a long-press gesture on a view, create and configure the
/// gesture, then add it to the view using the ``View/gesture(_:including:)``
/// modifier.
///
/// Add a long-press gesture to a ``Circle`` to animate its color from blue to
/// red, and then change it to green when the gesture ends:
///
///     struct LongPressGestureView: View {
///         @GestureState private var isDetectingLongPress = false
///         @State private var completedLongPress = false
///
///         var longPress: some Gesture {
///             LongPressGesture(minimumDuration: 3)
///                 .updating($isDetectingLongPress) { currentState, gestureState,
///                         transaction in
///                     gestureState = currentState
///                     transaction.animation = Animation.easeIn(duration: 2.0)
///                 }
///                 .onEnded { finished in
///                     self.completedLongPress = finished
///                 }
///         }
///
///         var body: some View {
///             Circle()
///                 .fill(self.isDetectingLongPress ?
///                     Color.red :
///                     (self.completedLongPress ? Color.green : Color.blue))
///                 .frame(width: 100, height: 100, alignment: .center)
///                 .gesture(longPress)
///         }
///     }
@MainActor
public struct LongPressGesture : Gesture, Sendable {

    /// The minimum duration of the long press that must elapse before the
    /// gesture succeeds.
    public var minimumDuration: Double

    /// The maximum distance that the long press can move before the gesture
    /// fails.
    public var maximumDistance: Double

    /// A set of input kinds that this gesture recognizes.
    public var inputKinds: GestureInputKinds

    /// Creates a long-press gesture with a minimum duration and a maximum
    /// distance that the interaction can move before the gesture fails.
    ///
    /// - Parameters:
    ///   - minimumDuration: The minimum duration of the long press that must
    ///     elapse before the gesture succeeds.
    ///   - maximumDistance: The maximum distance that the fingers or cursor
    ///     performing the long press can move before the gesture fails.
    public init(minimumDuration: Double = 0.5, maximumDistance: Double = 10) {
        self.minimumDuration = minimumDuration
        self.maximumDistance = maximumDistance
        self.inputKinds = .all
    }

    /// The type representing the gesture's value.
    public typealias Value = Bool

    /// The type of gesture representing the body of `Self`.
    public typealias Body = Never

    public static func _makeGesture(gesture: LongPressGesture, inputs: _GestureInputs) -> _GestureOutputs<Bool> {
        let slot = inputs.slots.allocate()
        return _GestureOutputs(GestureNode(
            run: { event, store in
                switch event.kind {
                case .down, .move where store.values[slot] == nil:
                    store.values[slot] = State(start: event.location, since: event.now)
                    return .pending(true)
                case .move:
                    guard let state = store.values[slot] as? State else { return .failed }
                    let dx = event.location.x - state.start.x, dy = event.location.y - state.start.y
                    if (dx * dx + dy * dy).squareRoot() > gesture.maximumDistance { store.values[slot] = nil; return .failed }
                    return .pending(true)
                case .tick:
                    guard let state = store.values[slot] as? State else { return .failed }
                    if event.now - state.since >= gesture.minimumDuration { store.values[slot] = nil; return .ended(true) }
                    return .pending(true)
                case .up:
                    guard let state = store.values[slot] as? State else { return .failed }
                    store.values[slot] = nil
                    return event.now - state.since >= gesture.minimumDuration ? .ended(true) : .failed
                case .cancel:
                    store.values[slot] = nil
                    return .failed
                }
            },
            deadline: { store in
                (store.values[slot] as? State).map { $0.since + gesture.minimumDuration }
            },
            reset: { store in store.values[slot] = nil },
        ))
    }
}

extension LongPressGesture {

    /// Creates a long-press gesture with a minimum duration, a maximum
    /// distance, and the input kinds the gesture recognizes.
    ///
    /// - Parameters:
    ///   - minimumDuration: The minimum duration of the long press that
    ///     must elapse before the gesture succeeds.
    ///   - maximumDistance: The maximum distance that the fingers or
    ///     cursor performing the long press can move before the gesture
    ///     fails.
    ///   - inputKinds: A set of input kinds that this gesture recognizes. If
    ///     not specified, the gesture will recognize all applicable input kinds
    ///     that a person can use to perform it.
    public init(minimumDuration: Double = 0.5, maximumDistance: Double = 10, inputKinds: GestureInputKinds = .all) {
        self.minimumDuration = minimumDuration
        self.maximumDistance = maximumDistance
        self.inputKinds = inputKinds
    }
}

extension LongPressGesture {

    private struct State {
        var start: Point3D
        var since: Double
    }
}