//
// PrimitiveGestures.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// A gesture that recognizes one or more taps.
@MainActor
public struct TapGesture: Gesture {
    public typealias Value = Void
    public typealias Body = Never

    /// The number of taps in a row that makes the gesture end.
    public var count: Int

    public init(count: Int = 1) {
        self.count = max(count, 1)
    }

    private struct State {
        var pressed = false
        var taps = 0
        var lastTime = -Double.infinity
    }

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

/// A gesture that recognizes a press held for a time.
@MainActor
public struct LongPressGesture: Gesture {
    public typealias Value = Bool
    public typealias Body = Never

    /// Seconds the press has to last.
    public var minimumDuration: Double
    /// How far, in points, the pointer may move before the gesture fails.
    public var maximumDistance: Double

    public init(minimumDuration: Double = 0.5, maximumDistance: Double = 10) {
        self.minimumDuration = minimumDuration
        self.maximumDistance = maximumDistance
    }

    private struct State {
        var start: Point3D
        var since: Double
    }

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

/// A gesture that recognizes a pointer dragged with the button down.
@MainActor
public struct DragGesture: Gesture {
    public typealias Body = Never

    /// What a drag reports.
    public struct Value: Equatable, Sendable {
        /// The time of the event, in seconds.
        public var time: Double
        /// The location of the pointer, in points, in the view's coordinates.
        public var location: Point3D
        /// Where the drag started.
        public var startLocation: Point3D
        /// How far the pointer moved since the start.
        public var translation: Size3D {
            Size3D(width: location.x - startLocation.x, height: location.y - startLocation.y, depth: 0)
        }

        /// The speed of the pointer, in points per second.
        public var velocity: Size3D
        /// Where the drag would end if it went on at the same speed for a quarter of a second.
        public var predictedEndLocation: Point3D {
            Point3D(x: location.x + velocity.width * 0.25, y: location.y + velocity.height * 0.25, z: location.z)
        }

        public var predictedEndTranslation: Size3D {
            Size3D(width: translation.width + velocity.width * 0.25, height: translation.height + velocity.height * 0.25, depth: 0)
        }
    }

    /// How far, in points, the pointer moves before the drag starts.
    public var minimumDistance: Double

    public init(minimumDistance: Double = 10) {
        self.minimumDistance = minimumDistance
    }

    private struct State {
        var start: Point3D
        var last: Point3D
        var lastTime: Double
        var velocity = Size3D.zero
        var active = false
    }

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

/// A gesture that recognizes a pinch. The window system this framework runs on reports no touch or trackpad gestures
/// (GLFW 3.4), so **this gesture never fires**: it stays possible for ever. The type exists so the code compiles as SwiftUI code.
@MainActor
public struct MagnifyGesture: Gesture {
    public typealias Value = Never
    public typealias Body = Never

    public var minimumScaleDelta: Double

    public init(minimumScaleDelta: Double = 0.01) {
        self.minimumScaleDelta = minimumScaleDelta
    }

    public static func _makeGesture(gesture _: MagnifyGesture, inputs _: _GestureInputs) -> _GestureOutputs<Never> {
        _GestureOutputs(GestureNode(run: { _, _ in .possible }))
    }
}

/// A gesture that recognizes a rotation. Like ``MagnifyGesture`` it **never fires** here: GLFW 3.4 reports no such input.
@MainActor
public struct RotateGesture: Gesture {
    public typealias Value = Never
    public typealias Body = Never

    public var minimumAngleDelta: Double

    public init(minimumAngleDelta: Double = 1) {
        self.minimumAngleDelta = minimumAngleDelta
    }

    public static func _makeGesture(gesture _: RotateGesture, inputs _: _GestureInputs) -> _GestureOutputs<Never> {
        _GestureOutputs(GestureNode(run: { _, _ in .possible }))
    }
}
