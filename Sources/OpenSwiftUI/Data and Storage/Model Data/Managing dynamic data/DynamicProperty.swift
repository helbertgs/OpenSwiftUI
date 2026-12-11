//
// DynamicProperty.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 21, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

/// An interface for a stored variable that updates an external property of a
/// view.
///
/// The view gives values to these properties prior to recomputing the view's
/// ``View/body-swift.property``.
public protocol DynamicProperty {
    // MARK: - Property(ies).

    static var _propertyBehaviors: UInt32 { get }

    /// The number of bytes the property occupies inside its container.
    static var _propertyStorageSize: Int { get }

    // MARK: - Function*s).

    /// Updates the underlying value of the stored value.
    ///
    /// OpenSwiftUI calls this function before rendering a view's
    /// ``View/body-swift.property`` to ensure the view has the most recent
    /// value.
    mutating func update()

    // MARK: - Static Function*s).

    @MainActor static func _makeProperty(
        in buffer: inout _DynamicPropertyBuffer, container: _GraphValue<some Any>, fieldOffset: Int,
        inputs: inout _GraphInputs,
    )
}

public extension DynamicProperty {
    // MARK: - Property(ies).

    static var _propertyBehaviors: UInt32 { 0 }

    static var _propertyStorageSize: Int { MemoryLayout<Self>.size }

    // MARK: - Function*s).

    /// Updates the underlying value of the stored value.
    ///
    /// OpenSwiftUI calls this function before rendering a view's
    /// ``View/body-swift.property`` to ensure the view has the most recent
    /// value.
    mutating func update() {}

    // MARK: - Static Function*s).

    /// Registers the dynamic properties stored inside this type.
    ///
    /// The default walks the stored fields of `Self` and calls `_makeProperty` on every field that is
    /// itself a `DynamicProperty`, adding the field's offset. This is what lets a user type that wraps
    /// `@State` be a `DynamicProperty` too.
    @MainActor static func _makeProperty(
        in buffer: inout _DynamicPropertyBuffer, container: _GraphValue<some Any>, fieldOffset: Int,
        inputs: inout _GraphInputs,
    ) {
        buffer.addProperties(
            of: Self.self, container: container, baseOffset: fieldOffset, inputs: &inputs,
        )
    }
}
