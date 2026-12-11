//
// State.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on May 10, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A property wrapper type that can read and write a value managed by OpenSwiftUI.
///
/// The value lives in a box owned by the view's *node* in the graph, not by the view struct, so it
/// survives the struct being recreated. The box is created when the node is built (`_makeProperty`)
/// and handed to each new copy of the struct before `body` runs (`update`).
@propertyWrapper
@MainActor
public struct State<Value>: DynamicProperty {
    /// The value before the property is attached to a node.
    private nonisolated(unsafe) let _initial: Value

    /// The node's box; `nil` until the node updates this copy.
    fileprivate nonisolated(unsafe) var _box: StateBox<Value>?

    /// Creates a state wrapper with an initial value.
    ///
    /// - Parameter wrappedValue: The initial state value.
    public nonisolated init(wrappedValue: Value) {
        _initial = wrappedValue
    }

    /// Creates a state wrapper with an initial value.
    public nonisolated init(initialValue value: Value) {
        self.init(wrappedValue: value)
    }

    /// The current state value.
    ///
    /// Reading inside `body` makes the view depend on the state. Before the view is attached to a node
    /// the initial value is returned, and writes are ignored.
    public var wrappedValue: Value {
        get {
            guard let box = _box else { return _initial }
            return box.value
        }
        nonmutating set {
            guard let box = _box else { return }
            box.value = newValue
        }
    }

    /// The projected value: a `Binding` to the state value.
    public var projectedValue: Binding<Value> {
        Binding(get: { wrappedValue }, set: { wrappedValue = $0 })
    }

    public static func _makeProperty(
        in buffer: inout _DynamicPropertyBuffer, container: _GraphValue<some Any>, fieldOffset: Int,
        inputs: inout _GraphInputs,
    ) {
        // The view the node was built from holds the initial value in its field.
        let state = withUnsafeBytes(of: container.wrappedValue) { bytes in
            (bytes.baseAddress! + fieldOffset).assumingMemoryBound(to: State<Value>.self).pointee
        }
        let attribute = inputs.environment.graph.input(name: "state \(Value.self)", state._initial)
        buffer.append(
            StateBox<Value>.Handle(box: StateBox(attribute: attribute)), fieldOffset: fieldOffset,
        )
    }
}

/// The node-owned storage behind a ``State``: a graph input.
@MainActor
final class StateBox<Value> {
    let attribute: Attribute<Value>

    init(attribute: Attribute<Value>) {
        self.attribute = attribute
    }

    /// The state value. Reading inside a rule registers a dependency; writing marks dependents dirty.
    var value: Value {
        get { attribute.wrappedValue }
        set { attribute.wrappedValue = newValue }
    }

    /// The `DynamicPropertyBox` that gives each copy of the view its node's box.
    struct Handle: DynamicPropertyBox {
        let box: StateBox<Value>

        func update(property: inout State<Value>, phase _: _GraphInputs.Phase) -> Bool {
            property._box = box
            return false
        }
    }
}
