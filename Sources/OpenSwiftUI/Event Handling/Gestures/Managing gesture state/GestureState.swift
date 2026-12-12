//
// GestureState.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A property wrapper type that updates a property while the user performs a
/// gesture and resets the property back to its initial state when the gesture
/// ends.
///
/// Declare a property as `@GestureState`, pass as a binding to it as a
/// parameter to a gesture's ``Gesture/updating(_:body:)`` callback, and receive
/// updates to it. A property that's declared as `@GestureState` implicitly
/// resets when the gesture becomes inactive, making it suitable for tracking
/// transient state.
///
/// Add a long-press gesture to a ``Circle``, and update the interface during
/// the gesture by declaring a property as `@GestureState`:
///
///     struct SimpleLongPressGestureView: View {
///         @GestureState private var isDetectingLongPress = false
///
///         var longPress: some Gesture {
///             LongPressGesture(minimumDuration: 3)
///                 .updating($isDetectingLongPress) { currentState, gestureState, transaction in
///                     gestureState = currentState
///                 }
///         }
///
///         var body: some View {
///             Circle()
///                 .fill(self.isDetectingLongPress ? Color.red : Color.green)
///                 .frame(width: 100, height: 100, alignment: .center)
///                 .gesture(longPress)
///         }
///     }
@MainActor
@propertyWrapper
public struct GestureState<Value> : DynamicProperty, ~Sendable {

    let _initial: Value
    let _reset: ((Value, inout Transaction) -> Void)?
    var _box: GestureStateBox<Value>?

    /// Creates a view state that's derived from a gesture.
    ///
    /// - Parameter wrappedValue: A wrapped value for the gesture state
    ///   property.
    public init(wrappedValue: Value) {
        _initial = wrappedValue
        _reset = nil
    }

    /// Creates a view state that's derived from a gesture with an initial
    /// value.
    ///
    /// - Parameter initialValue: An initial value for the gesture state
    ///   property.
    public init(initialValue: Value) {
        self.init(wrappedValue: initialValue)
    }

    /// Creates a view state that's derived from a gesture with a wrapped state
    /// value and a transaction to reset it.
    ///
    /// - Parameters:
    ///   - wrappedValue: A wrapped value for the gesture state property.
    ///   - resetTransaction: A transaction that provides metadata for view
    ///     updates.
    public init(wrappedValue: Value, resetTransaction: Transaction) {
        _initial = wrappedValue
        _reset = { _, transaction in transaction = resetTransaction }
    }

    /// Creates a view state that's derived from a gesture with an initial state
    /// value and a transaction to reset it.
    ///
    /// - Parameters:
    ///   - initialValue: An initial state value.
    ///   - resetTransaction: A transaction that provides metadata for view
    ///     updates.
    public init(initialValue: Value, resetTransaction: Transaction) {
        self.init(wrappedValue: initialValue, resetTransaction: resetTransaction)
    }

    /// Creates a view state that's derived from a gesture with a wrapped state
    /// value and a closure that provides a transaction to reset it.
    ///
    /// - Parameters:
    ///   - wrappedValue: A wrapped value for the gesture state property.
    ///   - reset: A closure that provides a ``Transaction``.
    public init(wrappedValue: Value, reset: @escaping (Value, inout Transaction) -> Void) {
        _initial = wrappedValue
        _reset = reset
    }

    /// Creates a view state that's derived from a gesture with an initial state
    /// value and a closure that provides a transaction to reset it.
    ///
    /// - Parameters:
    ///   - initialValue: An initial state value.
    ///   - reset: A closure that provides a ``Transaction``.
    public init(initialValue: Value, reset: @escaping (Value, inout Transaction) -> Void) {
        self.init(wrappedValue: initialValue, reset: reset)
    }

    /// The wrapped value referenced by the gesture state property.
    public var wrappedValue: Value {
        guard let box = _box else { return _initial }
        return box.attribute.wrappedValue
    }

    /// A binding to the gesture state property.
    public var projectedValue: GestureState<Value> {
        self
    }

    func set(_ value: Value, transaction: Transaction) {
        guard let box = _box else { return }
        box.attribute.graph.perform(transaction) { box.attribute.wrappedValue = value }
    }

    func reset() {
        guard let box = _box else { return }
        var transaction = Transaction()
        _reset?(box.attribute.wrappedValue, &transaction)
        box.attribute.graph.perform(transaction) { box.attribute.wrappedValue = _initial }
    }

    public static func _makeProperty(in buffer: inout _DynamicPropertyBuffer, container: _GraphValue<some Any>, fieldOffset: Int, inputs: inout _GraphInputs) {
        let state = withUnsafeBytes(of: container.wrappedValue) { bytes in
            (bytes.baseAddress! + fieldOffset).assumingMemoryBound(to: GestureState<Value>.self).pointee
        }
        let attribute = inputs.environment.graph.input(name: "gestureState \(Value.self)", state._initial)
        buffer.append(GestureStateBox<Value>.Handle(box: GestureStateBox(attribute: attribute)), fieldOffset: fieldOffset)
    }
}

extension GestureState : Sendable where Value : Sendable {
}
