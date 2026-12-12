//
// DragGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// A dragging motion that invokes an action as the drag-event sequence changes.
///
/// To recognize a drag gesture on a view, create and configure the gesture, and
/// then add it to the view using the ``View/gesture(_:including:)`` modifier.
///
/// Add a drag gesture to a ``Circle`` and change its color while the user
/// performs the drag gesture:
///
///     struct DragGestureView: View {
///         @State private var isDragging = false
///
///         var drag: some Gesture {
///             DragGesture()
///                 .onChanged { _ in self.isDragging = true }
///                 .onEnded { _ in self.isDragging = false }
///         }
///
///         var body: some View {
///             Circle()
///                 .fill(self.isDragging ? Color.red : Color.blue)
///                 .frame(width: 100, height: 100, alignment: .center)
///                 .gesture(drag)
///         }
///     }
@MainActor
public struct DragGesture : Gesture, Sendable {

    /// The attributes of a drag gesture.
    public struct Value : Equatable, Sendable {

        /// The time associated with the drag gesture's current event.
        public var time: Double

        /// The location of the drag gesture's current event.
        public var location: Point3D

        /// The location of the drag gesture's first event.
        public var startLocation: Point3D

        /// The total translation from the start of the drag gesture to the
        /// current event of the drag gesture.
        ///
        /// This is equivalent to `location.{x,y} - startLocation.{x,y}`.
        public var translation: Size3D {
            .init(
                width: location.x - startLocation.x,
                height: location.y - startLocation.y
            )
        }

        /// The current drag velocity.
        public var velocity: Size3D

        /// A prediction, based on the current drag velocity, of where the final
        /// location will be if dragging stopped now.
        public var predictedEndLocation: Point3D { 
            Point3D(
                x: location.x + velocity.width * 0.25, 
                y: location.y + velocity.height * 0.25, 
                z: location.z
            )
        }

        /// A prediction, based on the current drag velocity, of what the final
        /// translation will be if dragging stopped now.
        public var predictedEndTranslation: Size3D { 
            Size3D(
                width: translation.width + velocity.width * 0.25, 
                height: translation.height + velocity.height * 0.25, 
                depth: 0
            )
        }
    }

    /// The minimum dragging distance before the gesture succeeds.
    public var minimumDistance: Double

    /// The coordinate space in which to receive location values.
    public var coordinateSpace: CoordinateSpace

    /// A set of input kinds that this gesture recognizes.
    public var inputKinds: GestureInputKinds

    /// Creates a dragging gesture with the minimum dragging distance before the
    /// gesture succeeds, the coordinate space of the gesture's location, and
    /// the input kinds the gesture recognizes.
    ///
    /// - Parameters:
    ///   - minimumDistance: The minimum distance a person needs to drag
    ///     before the drag gesture begins.
    ///   - coordinateSpace: The coordinate space of the dragging gesture's
    ///     location.
    ///   - inputKinds: A set of input kinds that this gesture recognizes.
    ///     If not specified, the gesture will recognize all applicable input
    ///     kinds that a person can use to perform it.
    public init(minimumDistance: Double = 10, coordinateSpace: CoordinateSpace = .local, inputKinds: GestureInputKinds = .all) {
        self.minimumDistance = minimumDistance
        self.coordinateSpace = coordinateSpace
        self.inputKinds = inputKinds
    }

    public typealias Body = Never

    public static func _makeGesture(gesture: DragGesture, inputs: _GestureInputs) -> _GestureOutputs<Value> {
        let slot = inputs.slots.allocate()
        func value(_ state: State, _ event: GestureEvent) -> Value {
            Value(time: event.time, location: event.location, startLocation: state.start, velocity: state.velocity)
        }
        return _GestureOutputs(GestureNode(
            run: { event, store in
                switch event.kind {
                case .down:
                    store.values[slot] = State(start: event.location, last: event.location, lastTime: event.time)
                    return .possible
                case .move:
                    var state = store.values[slot] as? State ?? State(start: event.location, last: event.location, lastTime: event.time)
                    let dt = event.time - state.lastTime
                    if dt > 0 {
                        state.velocity = Size3D(width: (event.location.x - state.last.x) / dt, height: (event.location.y - state.last.y) / dt, depth: 0)
                        state.last = event.location
                        state.lastTime = event.time
                    }
                    let dx = event.location.x - state.start.x, dy = event.location.y - state.start.y
                    if !state.active, (dx * dx + dy * dy).squareRoot() >= gesture.minimumDistance { state.active = true }
                    store.values[slot] = state
                    return state.active ? .active(value(state, event)) : .possible
                case .up:
                    guard let state = store.values[slot] as? State else { return .failed }
                    store.values[slot] = nil
                    return state.active ? .ended(value(state, event)) : .failed
                case .cancel:
                    store.values[slot] = nil
                    return .failed
                case .tick:
                    return .possible
                }
            },
            reset: { store in store.values[slot] = nil },
        ))
    }
}

extension DragGesture {

    private struct State {
        var start: Point3D
        var last: Point3D
        var lastTime: Double
        var velocity = Size3D.zero
        var active = false
    }
}