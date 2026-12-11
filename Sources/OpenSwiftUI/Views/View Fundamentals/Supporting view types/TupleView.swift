//
// TupleView.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 21, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

/// A View created from a swift tuple of View values.
@frozen public struct TupleView<T>: View {
    // MARK: - Type Alias.

    /// The type of view representing the body of this view.
    ///
    /// When you create a custom view, Swift infers this type from your
    /// implementation of the required ``View/body-swift.property`` property.
    public typealias Body = Never

    // MARK: - Public Property(ies).

    public var value: T

    // MARK: - Constructor(s).

    @inlinable public init(_ value: T) {
        self.value = value
    }

    /// Builds the view outputs for this view within the attribute graph.
    ///
    /// - Parameters:
    ///   - view: The graph value wrapping this view instance.
    ///   - inputs: The view inputs propagated from the parent context.
    /// - Returns: The `_ViewOutputs` produced for this view.
    /// A `TupleView` outside a stack is laid out like a `VStack` with the default alignment and spacing
    /// (see Open Questions, Q-14 of the rendering PRD). Inside a stack the tuple expands into the stack's children.
    public static func _makeView(view: _GraphValue<TupleView<T>>, inputs: _ViewInputs) -> _ViewOutputs {
        .makeImplicitStack(view, inputs: inputs)
    }
}
