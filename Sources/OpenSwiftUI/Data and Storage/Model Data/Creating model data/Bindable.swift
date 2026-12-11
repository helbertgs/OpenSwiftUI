//
// Bindable.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

#if canImport(Observation)
    import Observation

    /// A property wrapper type that supports creating bindings to the mutable properties of observable objects.
    @MainActor
    @propertyWrapper
    @dynamicMemberLookup
    public struct Bindable<Value> {
        /// The wrapped object.
        public var wrappedValue: Value

        /// The bindable wrapper itself, so `$model.name` creates bindings.
        public var projectedValue: Bindable<Value> { self }

        /// Creates a bindable from `wrappedValue`.
        public init(wrappedValue: Value) {
            self.wrappedValue = wrappedValue
        }

        /// Creates a bindable from `wrappedValue`.
        public init(_ wrappedValue: Value) {
            self.wrappedValue = wrappedValue
        }

        /// Creates a bindable from the projection of another bindable.
        public init(projectedValue: Bindable<Value>) {
            self = projectedValue
        }
    }

    public extension Bindable where Value: AnyObject, Value: Observable {
        /// Returns a binding to the property of the observable object at `keyPath`.
        subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<Value, Subject>)
            -> Binding<Subject>
        {
            let object = wrappedValue
            return Binding(get: { object[keyPath: keyPath] }, set: { object[keyPath: keyPath] = $0 })
        }
    }
#endif
