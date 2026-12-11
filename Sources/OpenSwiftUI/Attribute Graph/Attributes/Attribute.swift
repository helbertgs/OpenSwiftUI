//
// Attribute.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jul 16, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

protocol AnyAttribute {}

/// A lightweight handle to a node in the attribute graph.
///
/// An `Attribute` is a pure handle backed by a single `UInt32` index, making a
/// copy only four bytes wide. The graph itself is never carried inside the
/// handle; it is accessed implicitly through `_GraphContext.current`.
///
/// This design mirrors Apple's internal AttributeGraph, where `Attribute<V>` is
/// a `UInt32` and the graph is an implicit context of the evaluating thread.
@MainActor
struct Attribute<V>: AnyAttribute {
    /// The index identifying this attribute's storage slot inside the graph arena.
    let index: UInt32

    /// The graph that owns this attribute's storage slot.
    ///
    /// Held weakly so that rules stored in the graph arena, which capture
    /// attributes, do not form a retain cycle back to the graph (G-05).
    /// Reading an attribute after its graph was released is a programming error.
    private weak let _graph: Graph?

    var graph: Graph {
        guard let graph = _graph else {
            fatalError("Attribute #\(index) was read after its Graph was deallocated")
        }
        return graph
    }

    /// The backing storage slot for this attribute within the graph's arena.
    var storage: Graph.Storage { graph.storage(at: index) }

    /// The current value of the attribute.
    ///
    /// Reading a derived attribute (rule) always recomputes it if stale or never
    /// computed, even outside `_GraphContext.withGraph`. Reading inside a rule
    /// additionally registers a dependency on the attribute being evaluated.
    /// Writing is only valid for input attributes.
    var wrappedValue: V {
        get {
            registerDependencyIfNeeded()
            recomputeIfNeeded()
            return storage._cachedValue as! V
        }
        nonmutating set {
            assert(storage.recompute == nil, "Não é possível setar um atributo derivado (rule)")
            // Equality cut: an equal value neither dirties dependents nor wakes the loop.
            if let old = storage._cachedValue, isEqual(old, newValue) { return }
            storage._cachedValue = newValue
            graph.recordChange(on: storage)
        }
    }

    /// Whether a write or invalidation is waiting to be consumed by this attribute
    /// (it is stale and will recompute on next read).
    var isPending: Bool { storage.isDirty }

    /// Sets a new `PropertyList`-backed value and records which keys changed,
    /// enabling fine-grained dirty propagation to downstream rules.
    func setValue(_ newValue: V, changedKeys: Set<ObjectIdentifier>) {
        assert(storage.recompute == nil, "Não é possível setar um atributo derivado (rule)")
        if let old = storage._cachedValue, isEqual(old, newValue) { return }
        storage._cachedValue = newValue
        graph.recordChange(on: storage, changedKeys: changedKeys)
    }

    /// Records a dependency edge from this attribute to the attribute currently
    /// being evaluated, when appropriate.
    private func registerDependencyIfNeeded() {
        guard let currentIdx = graph.currentStorageIndex,
              currentIdx != index
        else { return }

        let currentStorage = graph.storage(at: currentIdx)
        guard !storage.outgoing.contains(where: { $0.to === currentStorage }) else { return }

        let edge = Graph.Edge(from: storage, to: currentStorage)
        storage.outgoing.append(edge)
        currentStorage.incoming.append(edge)
    }

    /// Recomputes the attribute's value when it is dirty or has never been computed.
    ///
    /// Incoming dependency edges are cleared before recomputation so the fresh
    /// set of dependencies is captured during evaluation. After the initial
    /// computation, downstream edges are marked pending to signal that consumers
    /// must re-read the new value.
    ///
    /// A fresh `PropertyList.Tracker` is activated around the `recompute()` call
    /// so that any `PropertyList` reads (via `EnvironmentValues` or `Transaction`)
    /// record which keys were accessed. The recorded keys are stored on the
    /// storage for use by `flushPendingChanges`.
    private func recomputeIfNeeded() {
        guard let recompute = storage.recompute, storage.isDirty || storage._cachedValue == nil else { return }

        storage.removeIncomingEdges()

        graph.pushEvaluation(index)
        defer { graph.popEvaluation() }

        let tracker = PropertyList.Tracker()
        let wasInitial = storage._cachedValue == nil

        _GraphContext.withTracker(tracker) {
            recompute()
        }

        storage.trackedKeys = tracker.recordedKeys.isEmpty ? nil : tracker.recordedKeys

        if !wasInitial {
            for edge in storage.outgoing { edge.isPending = true }
        }
        storage.isDirty = false
    }

    /// Creates an attribute handle for the given arena index.
    ///
    /// This initializer is internal because only `AttributeGraph` is allowed to
    /// create attributes.
    ///
    /// - Parameters:
    ///   - index: The arena index of the backing storage slot.
    ///   - graph: The graph that owns this slot.
    init(index: UInt32, graph: Graph) {
        self.index = index
        _graph = graph
    }
}

// MARK: - Fine-grained EnvironmentValues mutation

extension Attribute where V == EnvironmentValues {
    /// Sets a single environment key on this attribute, recording the changed
    /// key identity so `flushPendingChanges` can skip downstream rules that
    /// never read that key.
    func set<K: EnvironmentKey>(_ key: K.Type, to value: K.Value) {
        var env = storage._cachedValue as! EnvironmentValues
        env[key] = value
        setValue(env, changedKeys: [ObjectIdentifier(K.self)])
    }
}

/// Compares two type-erased values; `false` unless both are the same `Equatable` type.
private func isEqual(_ lhs: Any, _ rhs: Any) -> Bool {
    func open<T: Equatable>(_ l: T) -> Bool {
        guard let r = rhs as? T else { return false }
        return l == r
    }
    guard let l = lhs as? any Equatable else { return false }
    return open(l)
}
