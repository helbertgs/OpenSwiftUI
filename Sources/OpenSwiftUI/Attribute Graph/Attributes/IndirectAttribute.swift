//
// IndirectAttribute.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// An attribute whose value is the value of another attribute, and whose source can be re-pointed.
///
/// Readers depend on the indirect node, not on the source, so ``set(source:)`` only has to mark
/// the node dirty for every reader to follow the new source.
@MainActor
struct IndirectAttribute<V> {
    /// Mutable state shared by every copy of the handle.
    private final class Box {
        var source: Attribute<V>
        let initial: Attribute<V>
        init(_ source: Attribute<V>) {
            self.source = source
            initial = source
        }
    }

    private let box: Box

    /// The node that readers depend on.
    let attribute: Attribute<V>

    /// Creates an indirect attribute that initially reads `source`.
    init(source: Attribute<V>) {
        let box = Box(source)
        self.box = box
        attribute = source.graph.rule(name: "indirect") { box.source.wrappedValue }
    }

    /// The attribute currently read.
    var source: Attribute<V> { box.source }

    /// The current value of the source.
    var value: V { attribute.wrappedValue }

    /// Points the node at `newSource` and marks readers dirty.
    func set(source newSource: Attribute<V>) {
        guard newSource.index != box.source.index else { return }
        box.source = newSource
        invalidate()
    }

    /// Points the node back at the source it was created with.
    func reset() {
        set(source: box.initial)
    }

    private func invalidate() {
        let storage = attribute.storage
        storage.removeIncomingEdges()
        storage.isDirty = true
        attribute.graph.onNeedsUpdate?()
    }
}
