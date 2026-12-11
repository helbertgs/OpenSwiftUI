//
// AnyTabContent.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// Type erased tab content.
public struct AnyTabContent<SelectionValue> : TabContent, Sendable where SelectionValue : Hashable {
    public var body: AnyTabContent<SelectionValue> {
        return self
    }

    /// The type used to drive selection for the containing tab view.
    public typealias TabValue = SelectionValue

    private let tabContent: SelectionValue

    /// Create an instance that type-erases `tabContent`.
    public init<T>(_ tabContent: T) where SelectionValue == T.TabValue, T : TabContent {
        fatalError("Not implemented yet")
    }

    /// The type of content representing the body of this content type.
    public typealias Body = AnyTabContent<SelectionValue>
}
