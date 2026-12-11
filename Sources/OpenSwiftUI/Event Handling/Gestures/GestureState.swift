//
// GestureState.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT



/// A property wrapper that keeps a value while a gesture is under way and puts it back when the gesture ends.
///
/// Only a gesture writes it, through ``Gesture/updating(_:body:)``; a view only reads it.
@propertyWrapper
@MainActor
public struct GestureState<Value>: DynamicProperty {
    private nonisolated(unsafe) let _initial: Value
    private nonisolated(unsafe) let _reset: (@MainActor (Value, inout Transaction) -> Void)?
    fileprivate nonisolated(unsafe) var _box: GestureStateBox<Value>?

    public nonisolated init(wrappedValue: Value) {
        _initial = wrappedValue
        _reset = nil
    }

    public nonisolated init(initialValue: Value) {
        self.init(wrappedValue: initialValue)
    }

    /// Creates the state with a transaction to use when it goes back to its initial value.
    public init(wrappedValue: Value, resetTransaction: Transaction) {
        _initial = wrappedValue
        _reset = { _, transaction in transaction = resetTransaction }
    }

    /// Creates the state with a function that adjusts the transaction of the reset.
    public init(wrappedValue: Value, reset: @escaping @MainActor (Value, inout Transaction) -> Void) {
        _initial = wrappedValue
        _reset = reset
    }

    /// The current value: the initial one when no gesture is updating it.
    public var wrappedValue: Value {
        guard let box = _box else { return _initial }
        return box.attribute.wrappedValue
    }

    /// The state itself, to pass to ``Gesture/updating(_:body:)``.
    public var projectedValue: GestureState<Value> { self }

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

@MainActor
final class GestureStateBox<Value> {
    let attribute: Attribute<Value>

    init(attribute: Attribute<Value>) {
        self.attribute = attribute
    }

    struct Handle: DynamicPropertyBox {
        let box: GestureStateBox<Value>

        func update(property: inout GestureState<Value>, phase _: _GraphInputs.Phase) -> Bool {
            property._box = box
            return false
        }
    }
}
