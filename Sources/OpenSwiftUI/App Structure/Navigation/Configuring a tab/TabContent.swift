//
// TabContent.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A type that provides content for programmatically selectable tabs in a
/// tab view.
///
/// A type conforming to this protocol inherits `@preconcurrency @MainActor`
/// isolation from the protocol if the conformance is included in the type's
/// base declaration:
///
///     struct MyCustomType: Transition {
///         // `@preconcurrency @MainActor` isolation by default
///     }
///
/// Isolation to the main actor is the default, but it's not required. Declare
/// the conformance in an extension to opt out of main actor isolation:
///
///     extension MyCustomType: Transition {
///         // `nonisolated` by default
///     }
///
@MainActor public protocol TabContent<TabValue> {

    /// The type used to drive selection for the containing tab view.
    associatedtype TabValue : Hashable where Self.TabValue == Self.Body.TabValue

    /// The type of content representing the body of this content type.
    associatedtype Body : TabContent

    /// The value of this type's nested content.
    @TabContentBuilder<Self.TabValue> @MainActor var body: Self.Body { get }
}

extension Never : TabContent {
    public typealias TabValue = Never
}
