//
// EnvironmentObject.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 22, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenCombine

/// A property wrapper type for an observable object supplied by a parent or
/// ancestor view.
///
/// An environment object invalidates the current view whenever the observable
/// object changes. If you declare a property as an environment object, be sure
/// to set a corresponding model object on an ancestor view by calling its
/// ``View/environmentObject(_:)`` modifier.
@MainActor
@propertyWrapper
public struct EnvironmentObject<ObjectType: OpenCombine.ObservableObject>: DynamicProperty {
    // MARK: - Property(ies).

    var _seed: Int = 0
    var _store: ObjectType?

    /// The underlying value referenced by the environment object.
    ///
    /// This property provides primary access to the value's data. However, you
    /// don't access `wrappedValue` directly. Instead, you use the property
    /// variable created with the ``EnvironmentObject`` attribute.
    ///
    /// When a mutable value changes, the new value is immediately available.
    /// However, a view displaying the value is updated asynchronously and may
    /// not show the new value immediately.
    public var wrappedValue: ObjectType {
        guard let store = _store else {
            fatalError(
                "No ObservableObject of type \(ObjectType.self) found. A View.environmentObject(_:) for \(ObjectType.self) may be missing as an ancestor of this view.",
            )
        }
        return store
    }

    /// A projection of the environment object that creates bindings to its
    /// properties using dynamic member lookup.
    ///
    /// Use the projected value to pass an environment object down a view
    /// hierarchy.
    public var projectedValue: EnvironmentObject<ObjectType>.Wrapper {
        .init(root: wrappedValue)
    }

    // MARK: - Constructor(s).

    /// Creates an environment object.
    public init() {}

    public static func _makeProperty(
        in buffer: inout _DynamicPropertyBuffer, container _: _GraphValue<some Any>, fieldOffset: Int,
        inputs: inout _GraphInputs,
    ) {
        buffer.append(
            EnvironmentObjectBox<ObjectType>(
                environment: inputs.environment,
                observation: ObjectObservation(graph: inputs.environment.graph),
            ),
            fieldOffset: fieldOffset,
        )
    }

    /// A wrapper of the underlying environment object that can create bindings
    /// to its properties using dynamic member lookup.
    @MainActor
    @dynamicMemberLookup
    public struct Wrapper {
        // MARK: - Property(ies).

        let root: ObjectType

        // MARK: - Subscript(s).

        /// Returns a binding to the resulting value of a given key path.
        ///
        /// - Parameter keyPath: A key path to a specific resulting value.
        ///
        /// - Returns: A new binding.
        public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, Subject>)
            -> Binding<Subject>
        {
            Binding(get: { root[keyPath: keyPath] }, set: { root[keyPath: keyPath] = $0 })
        }
    }
}

/// Reads the object of this type from the node's environment and follows its changes.
@MainActor
private struct EnvironmentObjectBox<ObjectType: OpenCombine.ObservableObject>: DynamicPropertyBox {
    let environment: Attribute<EnvironmentValues>
    let observation: ObjectObservation

    func update(property: inout EnvironmentObject<ObjectType>, phase _: _GraphInputs.Phase) -> Bool {
        let object = environment.wrappedValue[object: ObjectType.self]
        property._store = object
        if let object { observation.observe(object) }
        observation.track()
        return true
    }

    func destroy() { observation.destroy() }
}
