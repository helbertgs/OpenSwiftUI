//
// OptionalAttribute.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 29, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

protocol AnyOptionalAttribute {}

/// An input that may not exist (the parent's geometry, a focus target, a scroll target).
///
/// Stored as an index where `UInt32.max` means "none". It needs no generation: the
/// target lives as long as the `Subgraph` of its owner.
@MainActor
struct OptionalAttribute<V>: AnyOptionalAttribute {
    private static var none: UInt32 { .max }

    private var index: UInt32
    private weak var graph: Graph?

    /// An optional attribute that refers to nothing.
    init() {
        index = Self.none
        graph = nil
    }

    /// Creates an optional attribute from `attribute`; `nil` means none.
    init(_ attribute: Attribute<V>?) {
        index = attribute?.index ?? Self.none
        graph = attribute?.graph
    }

    /// Whether there is a target.
    var isNone: Bool { index == Self.none }

    /// The target attribute, or `nil` when there is none.
    var attribute: Attribute<V>? {
        guard index != Self.none, let graph else { return nil }
        return Attribute(index: index, graph: graph)
    }

    /// The target's value, or `nil` when there is none. Registers a dependency when present.
    var value: V? { attribute?.wrappedValue }

    /// Applies `transform` to the target attribute when there is one.
    func map<T>(_ transform: (Attribute<V>) -> Attribute<T>) -> OptionalAttribute<T> {
        OptionalAttribute<T>(attribute.map(transform))
    }
}
