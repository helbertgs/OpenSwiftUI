//
// Gesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT



import OpenSpatial

// MARK: - The engine

/// One input sample for a gesture, in the coordinates of the view the gesture is attached to.
struct GestureEvent {
    enum Kind { case down, move, up, cancel, tick }

    var kind: Kind
    /// In points, relative to the origin of the view's frame.
    var location: Point3D
    /// The time of the input event, in seconds. Only differences between events mean anything.
    var time: Double
    /// The time on the router's clock when the event was handled: what deadlines are measured against.
    var now: Double
    /// Whether the location is in the region of the view.
    var isInside: Bool
}

/// Where a gesture is, after an event (ADR 0003, section 3.3).
enum GestureStatus<Value> {
    /// Waiting for what starts it.
    case possible
    /// Under way but not claiming the input yet (a long press that is still being held).
    case pending(Value)
    /// Recognized and claiming the input: gestures that compete with it fail.
    case active(Value)
    case ended(Value)
    case failed

    var value: Value? {
        switch self {
        case let .pending(value), let .active(value), let .ended(value): value
        case .possible, .failed: nil
        }
    }

    func map<T>(_ transform: (Value) -> T) -> GestureStatus<T> {
        switch self {
        case .possible: .possible
        case let .pending(value): .pending(transform(value))
        case let .active(value): .active(transform(value))
        case let .ended(value): .ended(transform(value))
        case .failed: .failed
        }
    }
}

/// What a gesture keeps between events: one slot per primitive or modifier, numbered in the order the gesture is built.
@MainActor
final class GestureStore {
    var values: [Int: Any] = [:]
}

/// Hands out the slots of a gesture while it is built, so the same gesture gets the same slots every time.
@MainActor
final class GestureSlots {
    private var next = 0
    func allocate() -> Int {
        defer { next += 1 }
        return next
    }
}

/// The inputs of ``Gesture/_makeGesture(gesture:inputs:)``.
@MainActor
public struct _GestureInputs {
    let slots = GestureSlots()
    init() {}
}

/// The result of ``Gesture/_makeGesture(gesture:inputs:)``: the state machine of the gesture.
@MainActor
public struct _GestureOutputs<Value> {
    let node: GestureNode<Value>

    init(_ node: GestureNode<Value>) {
        self.node = node
    }
}

/// The state machine of a gesture. It keeps no state itself: the state is in the ``GestureStore`` of the target.
@MainActor
final class GestureNode<Value> {
    let run: (GestureEvent, GestureStore) -> GestureStatus<Value>
    let deadline: (GestureStore) -> Double?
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

// MARK: - The protocol

/// An instance that describes how people interact with a view and what the interaction yields.
///
/// Gestures here are state machines that the window's input router drives (ADR 0003, section 3). A gesture that is made of
/// other gestures implements ``body``; a primitive one has `Body == Never` and implements `_makeGesture`.
@MainActor
public protocol Gesture {
    /// What the gesture yields while it is under way and when it ends.
    associatedtype Value

    /// The type of gesture this one is made of.
    associatedtype Body: Gesture

    /// The gesture this one is made of.
    var body: Self.Body { get }

    static func _makeGesture(gesture: Self, inputs: _GestureInputs) -> _GestureOutputs<Self.Value>
}

public extension Gesture {
    static func _makeGesture(gesture: Self, inputs: _GestureInputs) -> _GestureOutputs<Self.Value> where Self.Body.Value == Self.Value {
        Body._makeGesture(gesture: gesture.body, inputs: inputs)
    }
}

public extension Gesture where Body == Never {
    var body: Never { fatalError("\(Self.self) is a primitive gesture: it has no body") }
}

extension Never: Gesture {
    public typealias Value = Never
    public static func _makeGesture(gesture _: Never, inputs _: _GestureInputs) -> _GestureOutputs<Never> {
        fatalError()
    }
}

/// Which gestures of a view and of its subviews take part.
public struct GestureMask: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    /// Only the gestures of the view the modifier is applied to.
    public static let gesture = GestureMask(rawValue: 1 << 0)
    /// Only the gestures of the subviews.
    public static let subviews = GestureMask(rawValue: 1 << 1)
    public static let all: GestureMask = [.gesture, .subviews]
    public static let none: GestureMask = []
}

// MARK: - Callbacks

public extension Gesture {
    /// Runs `action` when the gesture ends.
    func onEnded(_ action: @escaping (Value) -> Void) -> _EndedGesture<Self> {
        _EndedGesture(base: self, action: action)
    }

    /// Runs `action` when the value of the gesture changes.
    func onChanged(_ action: @escaping (Value) -> Void) -> _ChangedGesture<Self> where Value: Equatable {
        _ChangedGesture(base: self, action: action)
    }

    /// Updates `state` while the gesture is under way. The state goes back to its initial value when the gesture ends or fails.
    func updating<State>(_ state: GestureState<State>, body: @escaping (Value, inout State, inout Transaction) -> Void) -> GestureStateGesture<Self, State> {
        GestureStateGesture(base: self, state: state, body: body)
    }
}

/// A gesture that runs an action when its base ends.
@MainActor
public struct _EndedGesture<Base: Gesture>: Gesture {
    public typealias Value = Base.Value
    public typealias Body = Never
    var base: Base
    var action: (Base.Value) -> Void

    public static func _makeGesture(gesture: _EndedGesture<Base>, inputs: _GestureInputs) -> _GestureOutputs<Base.Value> {
        let base = Base._makeGesture(gesture: gesture.base, inputs: inputs).node
        return _GestureOutputs(GestureNode(
            run: { event, store in
                let status = base.run(event, store)
                if case let .ended(value) = status { gesture.action(value) }
                return status
            },
            deadline: base.deadline,
            reset: base.reset,
        ))
    }
}

/// A gesture that runs an action when the value of its base changes.
@MainActor
public struct _ChangedGesture<Base: Gesture>: Gesture where Base.Value: Equatable {
    public typealias Value = Base.Value
    public typealias Body = Never
    var base: Base
    var action: (Base.Value) -> Void

    public static func _makeGesture(gesture: _ChangedGesture<Base>, inputs: _GestureInputs) -> _GestureOutputs<Base.Value> {
        let base = Base._makeGesture(gesture: gesture.base, inputs: inputs).node
        let slot = inputs.slots.allocate()
        return _GestureOutputs(GestureNode(
            run: { event, store in
                let status = base.run(event, store)
                switch status {
                case let .pending(value), let .active(value):
                    if (store.values[slot] as? Base.Value) != value {
                        store.values[slot] = value
                        gesture.action(value)
                    }
                case .ended, .failed:
                    store.values[slot] = nil
                case .possible:
                    break
                }
                return status
            },
            deadline: base.deadline,
            reset: { store in
                store.values[slot] = nil
                base.reset(store)
            },
        ))
    }
}

/// A gesture that updates a ``GestureState`` while its base is under way.
@MainActor
public struct GestureStateGesture<Base: Gesture, State>: Gesture {
    public typealias Value = Base.Value
    public typealias Body = Never
    var base: Base
    var state: GestureState<State>
    var body: (Base.Value, inout State, inout Transaction) -> Void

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
