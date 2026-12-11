//
// ObservedObject.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 21, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenCombine

/// A property wrapper type that subscribes to an observable object and
/// invalidates a view whenever the observable object changes.
@MainActor
@frozen
@propertyWrapper
public struct ObservedObject<ObjectType: OpenCombine.ObservableObject>: DynamicProperty {
    // MARK: - Public Property(ies).

    /// The underlying value referenced by the observed object.
    ///
    /// This property provides primary access to the value's data. However, you
    /// don't access `wrappedValue` directly. Instead, you use the property
    /// variable created with the `@ObservedObject` attribute.
    ///
    /// When a mutable value changes, the new value is immediately available.
    /// However, a view displaying the value is updated asynchronously and may
    /// not show the new value immediately.
    public var wrappedValue: ObjectType {
        projectedValue.value
    }

    /// A projection of the observed object that creates bindings to its
    /// properties using dynamic member lookup.
    ///
    /// Use the projected value to pass a binding value down a view hierarchy.
    /// To get the `projectedValue`, prefix the property variable with `$`.
    public var projectedValue: ObservedObject<ObjectType>.Wrapper

    /// Creates an observed object with an initial value.
    /// - Parameter initialValue: An initial value.
    @inlinable public init(wrappedValue: ObjectType) {
        projectedValue = .init(value: wrappedValue)
    }

    public static func _makeProperty(
        in buffer: inout _DynamicPropertyBuffer, container _: _GraphValue<some Any>, fieldOffset: Int,
        inputs: inout _GraphInputs,
    ) {
        buffer.append(
            ObservedObjectBox<ObjectType>(
                observation: ObjectObservation(graph: inputs.environment.graph),
            ), fieldOffset: fieldOffset,
        )
    }

    // MARK: - Wrapper

    /// A wrapper of the underlying observable object that can create bindings to
    /// its properties using dynamic member lookup.
    @MainActor
    @frozen
    @dynamicMemberLookup
    public struct Wrapper {
        // MARK: - Property(ies).

        let value: ObjectType

        // MARK: - Constructor(s).

        public init(value: ObjectType) {
            self.value = value
        }

        // MARK: - Subscript(s).

        /// Returns a binding to the resulting value of a given key path.
        ///
        /// - Parameter keyPath  : A key path to a specific resulting value.
        /// - Returns: A new binding.
        public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, Subject>)
            -> Binding<Subject>
        {
            .init(
                get: { value[keyPath: keyPath] },
                set: { value[keyPath: keyPath] = $0 },
            )
        }
    }
}

/// Subscribes to the object the view holds now, and to the next one if the view is handed another.
@MainActor
private struct ObservedObjectBox<ObjectType: OpenCombine.ObservableObject>: DynamicPropertyBox {
    let observation: ObjectObservation

    func update(property: inout ObservedObject<ObjectType>, phase _: _GraphInputs.Phase) -> Bool {
        observation.observe(property.wrappedValue)
        observation.track()
        return false
    }

    func destroy() { observation.destroy() }
}
