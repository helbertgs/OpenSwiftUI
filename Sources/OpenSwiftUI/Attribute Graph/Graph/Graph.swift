//
// Graph.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jul 16, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

/// A dependency graph implemented as an arena of `AttributeStorage`.
///
/// `Attribute<Value>` is a struct holding a `UInt32` indexq.
/// The `@MainActor` isolation reflects OpenSwiftUI's reality: the
/// view graph is always manipulated on the main thread.
@MainActor
final class Graph {
    /// The contiguous arena holding every node in the graph.
    ///
    /// A `nil` entry is a free slot, released by `Subgraph.invalidate()` and waiting in
    /// the free list to be reused.
    private(set) var arena: [Storage?] = []

    /// The generation of every slot; incremented each time the slot is released.
    private(set) var generations: [UInt32] = []

    /// Indices of released slots, reused (last in, first out) by new attributes.
    private var freeList: [UInt32] = []

    /// The subgraph that owns the attributes created right now, if any.
    var currentSubgraph: Subgraph?

    /// The storage of the live attribute at `index`.
    ///
    /// Reading a released slot is a programming error.
    func storage(at index: UInt32) -> Storage {
        guard let storage = arena[Int(index)] else {
            fatalError("Attribute #\(index) was read after its Subgraph was invalidated")
        }
        return storage
    }

    /// The current generation of the slot at `index`.
    func generation(of index: UInt32) -> UInt32 { generations[Int(index)] }

    /// Whether the slot at `index` is free (released and not yet reused).
    func isFree(_ index: UInt32) -> Bool { arena[Int(index)] == nil }

    /// The number of live attributes.
    var liveCount: Int { arena.count - freeList.count }

    /// The graph clock, in seconds. Rules read it through ``timeAttribute``.
    var time: Double = 0

    /// The clock as an attribute, so rules that read it are re-evaluated by ``setTime(_:)``.
    private(set) lazy var timeAttribute: Attribute<Double> = input(name: "time", 0)

    /// Slots of stateful rules that asked to run again at a given time.
    var deadlines: [UInt32: Double] = [:]

    /// Mutations waiting for the next ``update()``, with the transaction they were made under.
    var queuedTransactions: [(transaction: Transaction, mutation: () -> Void)] = []

    /// The transaction of the mutation being applied, or an empty one.
    var currentTransaction = Transaction()

    /// Projection attributes already created, by `(parent, generation, keyPath)`.
    private var offsetCache: [OffsetKey: (index: UInt32, generation: UInt32)] = [:]

    /// The cached projection for `key`, if it is still alive.
    func cachedOffset(for key: OffsetKey) -> UInt32? {
        guard let entry = offsetCache[key] else { return nil }
        guard !isFree(entry.index), generation(of: entry.index) == entry.generation else {
            offsetCache[key] = nil
            return nil
        }
        return entry.index
    }

    /// Remembers `index` as the projection for `key`.
    func cacheOffset(_ index: UInt32, for key: OffsetKey) {
        offsetCache[key] = (index, generation(of: index))
    }

    /// Claims a slot (a free one when available) and registers it with the current subgraph.
    private func allocate(name: String) -> Storage {
        let index: UInt32
        if let free = freeList.popLast() {
            index = free
        } else {
            index = UInt32(arena.count)
            arena.append(nil)
            generations.append(0)
        }
        let storage = Storage(index: index, name: name)
        arena[Int(index)] = storage
        currentSubgraph?.adopt(index)
        return storage
    }

    /// Releases the slot at `index`: detaches its edges, bumps its generation and frees it.
    ///
    /// Dependents that live outside the released set are marked dirty so they re-read.
    func release(_ index: UInt32) {
        guard let storage = arena[Int(index)] else { return }
        storage.removeIncomingEdges()
        for edge in storage.outgoing {
            edge.to.incoming.removeAll { $0 === edge }
            edge.to.isDirty = true
        }
        storage.outgoing = []
        storage.recompute = nil
        deadlines[index] = nil
        arena[Int(index)] = nil
        generations[Int(index)] &+= 1
        freeList.append(index)
    }

    /// The stack of attribute indices currently being evaluated.
    ///
    /// `@MainActor` guarantees single-threaded access, so no lock is required.
    private var _evaluationStack: [UInt32] = []

    /// The index of the attribute at the top of the evaluation stack, if any.
    var currentStorageIndex: UInt32? { _evaluationStack.last }

    /// Pushes an attribute index onto the evaluation stack.
    ///
    /// - Parameter index: The index of the attribute beginning evaluation.
    func pushEvaluation(_ index: UInt32) {
        _evaluationStack.append(index)
    }

    /// Pops the most recently pushed attribute index from the evaluation stack.
    func popEvaluation() {
        _evaluationStack.removeLast()
    }

    /// Called synchronously whenever any input attribute changes.
    ///
    /// `ViewGraph` sets this to `{ [weak self] in self?.needsUpdate = true }` so
    /// the render loop learns about state changes without polling.
    var onNeedsUpdate: (@MainActor () -> Void)?

    /// The current environment attribute for this graph.
    ///
    /// Set by `ViewGraph` after creating the root environment attribute, and
    /// updated whenever `EnvironmentModifier` injects a scoped environment.
    /// `Environment<Value>.update()` reads this to populate `_environmentValues`
    /// before the body rule re-executes.
    var currentEnvironment: Attribute<EnvironmentValues>?

    /// Records that `storage` was modified and synchronously marks its dependents dirty.
    ///
    /// - Parameters:
    ///   - storage: The attribute storage that changed.
    ///   - changedKeys: When the storage holds a `PropertyList`-backed value,
    ///     the set of key identities that actually changed. `nil` for plain values.
    func recordChange(on storage: Storage, changedKeys: Set<ObjectIdentifier>? = nil) {
        for edge in storage.outgoing {
            // Fine-grained check: skip if the downstream node only reads
            // keys that didn't change.
            if let changedKeys,
               let tracked = edge.to.trackedKeys,
               tracked.isDisjoint(with: changedKeys)
            {
                continue
            }
            edge.isPending = true
            edge.to.isDirty = true
        }
        onNeedsUpdate?()
    }

    /// Kept for source compatibility: invalidation is now synchronous
    /// (see ``recordChange(on:changedKeys:)``), so there is nothing left to flush.
    func flushPendingChanges() {}

    /// Creates an input attribute holding an explicit initial value.
    ///
    /// The returned `Attribute<Value>` is a pure handle (only a `UInt32` index);
    /// the graph is not carried inside it and is instead reached via
    /// `_GraphContext`.
    ///
    /// - Parameters:
    ///   - name: An optional debug name; defaults to the lowercased type name.
    ///   - value: The initial value stored in the attribute.
    /// - Returns: A handle to the newly created input attribute.
    /// - Example:
    /// ```swift
    /// let count = graph.input(name: "count", 0)
    /// ```
    @discardableResult
    func input<Value>(name: String? = nil, _ value: Value) -> Attribute<Value> {
        let storage = allocate(name: name ?? "\(Value.self)".lowercased())
        storage._cachedValue = value
        return Attribute(index: storage.index, graph: self)
    }

    /// Creates a derived attribute whose value is produced by a rule closure.
    ///
    /// The rule is evaluated lazily and re-evaluated when its dependencies
    /// change. The returned handle is a pure index; the graph is accessed
    /// implicitly during evaluation.
    ///
    /// - Parameters:
    ///   - name: An optional debug name; defaults to the lowercased type name.
    ///   - rule: A closure that computes the derived value.
    /// - Returns: A handle to the newly created derived attribute.
    /// - Example:
    /// ```swift
    /// let a = graph.input(2)
    /// let doubled = graph.rule { a.wrappedValue * 2 }
    /// ```
    @discardableResult
    func rule<Value>(name: String? = nil, _ rule: @escaping () -> Value) -> Attribute<Value> {
        let storage = allocate(name: name ?? "\(Value.self)".lowercased())
        let idx = storage.index
        let attr = Attribute<Value>(index: idx, graph: self)
        storage.recompute = { [weak self, weak storage] in
            guard self != nil, let storage else { return }
            storage._cachedValue = rule()
        }
        return attr
    }

    /// Creates an empty attribute graph.
    init() {}
}
