//
// Subgraph.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 29, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// A group of attributes that live and die together.
///
/// While a subgraph is *current* (see ``apply(_:)``), every attribute created in its
/// graph belongs to it. Invalidating the subgraph releases those attribute slots
/// (and its children's) back to the graph, which bumps their generation so stale
/// references can tell the slot is no longer theirs.
@MainActor
final class Subgraph {
    /// The graph that owns the attributes of this subgraph.
    private(set) weak var graph: Graph?

    /// The subgraph this one was created under, if any.
    private(set) weak var parent: Subgraph?

    /// The child subgraphs, invalidated together with this one.
    private(set) var children: [Subgraph] = []

    /// The slots owned directly by this subgraph.
    private(set) var indices: [UInt32] = []

    /// Whether the subgraph is still alive. `false` after ``invalidate()``.
    private(set) var isValid = true

    /// Creates a subgraph in `graph`, optionally as a child of `parent`.
    init(graph: Graph, parent: Subgraph? = nil) {
        self.graph = graph
        self.parent = parent
        parent?.children.append(self)
    }

    /// Records that the slot `index` belongs to this subgraph.
    func adopt(_ index: UInt32) {
        indices.append(index)
    }

    /// Runs `body` with this subgraph as the graph's current subgraph.
    @discardableResult
    func apply<R>(_ body: () throws -> R) rethrows -> R {
        guard let graph else { return try body() }
        let previous = graph.currentSubgraph
        graph.currentSubgraph = self
        defer { graph.currentSubgraph = previous }
        return try body()
    }

    /// Releases every slot of this subgraph and its children.
    ///
    /// Children are invalidated first. Invalidating twice is harmless.
    func invalidate() {
        guard isValid else { return }
        isValid = false
        for child in children { child.invalidate() }
        children = []
        if let graph {
            for index in indices { graph.release(index) }
            if graph.currentSubgraph === self { graph.currentSubgraph = parent }
        }
        indices = []
        parent?.children.removeAll { $0 === self }
    }
}
