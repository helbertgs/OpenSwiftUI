//
// EnvironmentObjectKey.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenCombine

/// The environment key under which the object of type `ObjectType` is stored (one object per type).
struct EnvironmentObjectKey<ObjectType: OpenCombine.ObservableObject>: EnvironmentKey {
    static var defaultValue: ObjectType? { nil }

    static func _valuesEqual(_ lhs: ObjectType?, _ rhs: ObjectType?) -> Bool {
        lhs === rhs
    }
}

/// A hashable token for `ObjectType`, so a key path can address the object of that type.
struct EnvironmentObjectSlot<ObjectType: OpenCombine.ObservableObject>: Hashable {
    init() {}
}

extension EnvironmentValues {
    /// The `ObservableObject` of type `ObjectType` in this environment, or `nil`.
    subscript<ObjectType: OpenCombine.ObservableObject>(
        object _: EnvironmentObjectSlot<ObjectType>,
    ) -> ObjectType? {
        get { self[EnvironmentObjectKey<ObjectType>.self] }
        set { self[EnvironmentObjectKey<ObjectType>.self] = newValue }
    }

    /// The `ObservableObject` of type `ObjectType` in this environment, or `nil`.
    subscript<ObjectType: OpenCombine.ObservableObject>(object _: ObjectType.Type) -> ObjectType? {
        get { self[EnvironmentObjectKey<ObjectType>.self] }
        set { self[EnvironmentObjectKey<ObjectType>.self] = newValue }
    }
}
