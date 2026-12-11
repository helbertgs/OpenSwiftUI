//
// WeakAttribute.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 29, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

protocol AnyWeakAttribute {}

/// A reference to an attribute that does not keep it alive.
///
/// It remembers the slot's `(index, generation)`. Once the target's `Subgraph` is
/// invalidated the generation moves on and the reference resolves to `nil`, even if
/// the slot was reused by another attribute.
@MainActor
struct WeakAttribute<V>: AnyWeakAttribute {
    private let index: UInt32
    private let generation: UInt32
    private weak let graph: Graph?

    /// A weak attribute that refers to nothing.
    init() {
        index = .max
        generation = 0
        graph = nil
    }

    /// Creates a weak reference to `attribute`.
    init(_ attribute: Attribute<V>) {
        index = attribute.index
        graph = attribute.graph
        generation = attribute.graph.generation(of: attribute.index)
    }

    /// The target attribute, or `nil` when it was invalidated or the graph is gone.
    var attribute: Attribute<V>? {
        guard let graph, index != .max,
              Int(index) < graph.generations.count,
              graph.generation(of: index) == generation,
              !graph.isFree(index)
        else { return nil }
        return Attribute(index: index, graph: graph)
    }

    /// The target's value, or `nil` when the target is gone.
    ///
    /// Reading inside a rule registers a dependency, so the reader is marked dirty
    /// when the target is invalidated and then reads `nil`.
    var value: V? { attribute?.wrappedValue }
}
