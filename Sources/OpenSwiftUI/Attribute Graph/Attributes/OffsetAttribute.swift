//
// OffsetAttribute.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Graph {
    /// Identifies a projection: which parent slot (and generation) and which key path.
    struct OffsetKey: Hashable {
        let parent: UInt32
        let generation: UInt32
        let keyPath: AnyKeyPath
    }
}

extension Attribute {
    /// An attribute projecting `keyPath` of this attribute's value.
    ///
    /// The projection is cached per `(parent, keyPath)`: asking twice returns the same
    /// attribute instead of a new rule each time.
    func offset<T>(_ keyPath: KeyPath<V, T>) -> Attribute<T> {
        let key = Graph.OffsetKey(
            parent: index, generation: graph.generation(of: index), keyPath: keyPath,
        )
        if let cached = graph.cachedOffset(for: key) {
            return Attribute<T>(index: cached, graph: graph)
        }
        let parent = self
        let projected = graph.rule(name: "offset") { parent.wrappedValue[keyPath: keyPath] }
        graph.cacheOffset(projected.index, for: key)
        return projected
    }
}
