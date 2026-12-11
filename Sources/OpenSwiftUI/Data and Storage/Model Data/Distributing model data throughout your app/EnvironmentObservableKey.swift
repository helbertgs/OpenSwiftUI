//
// EnvironmentObservableKey.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// The environment key under which the `Observable` object of type `ObjectType` is stored (one object per type).
struct EnvironmentObservableKey<ObjectType: AnyObject & Observable>: EnvironmentKey {
    static var defaultValue: ObjectType? { nil }

    static func _valuesEqual(_ lhs: ObjectType?, _ rhs: ObjectType?) -> Bool {
        lhs === rhs
    }
}

/// A hashable token for `ObjectType`, so a key path can address the object of that type.
struct EnvironmentObservableSlot<ObjectType: AnyObject & Observable>: Hashable {
    init() {}
}

extension EnvironmentValues {
    /// The `Observable` object of type `ObjectType` in this environment, or `nil`.
    subscript<ObjectType: AnyObject & Observable>(
        observable _: EnvironmentObservableSlot<ObjectType>,
    ) -> ObjectType? {
        get { self[EnvironmentObservableKey<ObjectType>.self] }
        set { self[EnvironmentObservableKey<ObjectType>.self] = newValue }
    }
}
