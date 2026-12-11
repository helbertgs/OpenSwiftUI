//
// GraphHost.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 19, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import Synchronization

/// A graph host that manages a node in the runtime graph hierarchy.
///
/// `GraphHost` serves as the base class for `AppGraph`, `SceneGraph`, and `ViewGraph`,
/// providing common functionality for managing parent-child relationships and lifecycle.
@MainActor class GraphHost {
    static var current: GraphHost?

    let data: GraphHost.Data
    let updateGroup: UpdateGroup

    /// Wakes the event loop; shared with the loop, which closes it before the platform terminates.
    nonisolated let waker: LoopWaker?

    /// Set by ``invalidate()`` (from any thread) and consumed on the main actor.
    private nonisolated let invalidationRequested = Atomic<Bool>(false)

    /// How many asynchronous transactions were queued, used as their identifier.
    private var transactionCount = 0

    var environment: EnvironmentValues {
        get { data.environment }
        set { data.environment = newValue }
    }

    var globalSubgraph: Subgraph {
        get { data.globalSubgraph }
        set { data.globalSubgraph = newValue }
    }

    var graph: Graph {
        get { data.graph }
        set { data.graph = newValue }
    }

    var graphInputs: _GraphInputs {
        get { data.inputs }
        set { data.inputs = newValue }
    }

    private(set) var hasPendingTransactions: Bool = false

    var hostPreferenceValues: Attribute<PreferenceValues>?

    var isInstantiated: Bool = false

    static var isUpdating: Bool = false

    var isValid: Bool = false

    var lastHostPreferencesSeed: VersionSeed = .init(value: 0)

    var mayDeferUpdate: Bool = false

    var needsTransaction: Bool = false

    var removedState: GraphHost.RemovedState = .unattached

    var rootSubgraph: Subgraph {
        get { data.rootSubgraph }
        set { data.rootSubgraph = newValue }
    }

    /// Asks for an update and wakes the loop. Safe to call from any thread.
    nonisolated func invalidate() {
        invalidationRequested.store(true, ordering: .releasing)
        waker?.wake()
    }

    /// Whether ``invalidate()`` was called since the last time this was consumed.
    func consumeInvalidation() -> Bool {
        invalidationRequested.exchange(false, ordering: .acquiringAndReleasing)
    }

    func instantiate() {
        guard !isInstantiated else { return }
        isInstantiated = true
        isValid = true
    }

    init(updateGroup: UpdateGroup, data: GraphHost.Data, waker: LoopWaker? = nil) {
        self.updateGroup = updateGroup
        self.data = data
        self.waker = waker
    }

    func addPreference(_: (some HostPreferenceKey).Type) {
        fatalError("not implemented yet")
    }

    func uninstantiate(immediately _: Bool) {
        fatalError("not implemented yet")
    }

    func uninstantiate() {
        fatalError("not implemented yet")
    }

    func incrementPhase() {
        fatalError("not implemented yet")
    }

    /// Runs `do` now, under `transaction` when one is given.
    func runTransaction(_ transaction: Transaction?, do work: () -> Void, id _: Int?) {
        graph.perform(transaction ?? Transaction(), work)
    }

    /// Applies the queued transactions.
    func runTransaction() {
        flushTransactions()
    }

    func setEnvironment(_ environment: EnvironmentValues) {
        data.environment = environment
    }

    /// Receives the values the parent pushes into the root of this graph, and asks for an update.
    func setNeedsUpdate(mayDeferUpdate: Bool, values: ViewGraphRootValues) {
        self.mayDeferUpdate = mayDeferUpdate
        if let environment = values.environment { setEnvironment(environment) }
        if let transaction = values.transaction { data.transaction = transaction }
        if let time = values.time { setTime(time) }
        if let phase = values.scenePhase { setScenePhase(phase) }
        needsTransaction = true
        invalidate()
    }

    /// The scene phase the parent last pushed.
    private(set) var scenePhase: ScenePhase = .inactive

    func setScenePhase(_ phase: ScenePhase) {
        scenePhase = phase
    }

    func preferenceValue<A: HostPreferenceKey>(_: A.Type) -> A {
        fatalError("not implemented yet")
    }

    func asyncTransaction(
        _: Transaction, id _: Transaction.ID, invalidating _: Attribute<some Any>,
        style _: _GraphMutation_Style, mayDeferUpdate _: Bool,
    ) -> Int {
        fatalError("not implemented yet")
    }

    func asyncTransaction<A>(
        _: Transaction, id _: Transaction.ID, setting _: Attribute<A>, to _: A,
        style _: _GraphMutation_Style, mayDeferUpdate _: Bool,
    ) -> Int {
        fatalError("not implemented yet")
    }

    func asyncTransaction(
        _: Transaction, id _: Transaction.ID, mutation _: some GraphMutation, style _: _GraphMutation_Style,
        mayDeferUpdate _: Bool,
    ) -> Int {
        fatalError("not implemented yet")
    }

    /// Queues `handler` to run, under `transaction`, at the start of the next update.
    @discardableResult
    func asyncTransaction(
        _ transaction: Transaction, id _: Transaction.ID, _ handler: @escaping () -> Void,
    ) -> Int {
        transactionCount += 1
        hasPendingTransactions = true
        graph.enqueue(transaction, handler)
        return transactionCount
    }

    func emptyTransaction(_: Transaction) -> Int {
        fatalError("not implemented yet")
    }

    func preferenceValues() -> PreferenceValues {
        fatalError("not implemented yet")
    }

    func removePreference(_: (some HostPreferenceKey).Type) {
        fatalError("not implemented yet")
    }

    /// Applies every queued transaction now.
    func flushTransactions() {
        graph.update()
        hasPendingTransactions = false
        data.transactionSeed += 1
    }

    static func globalTransaction(
        _: Transaction, id _: Transaction.ID, mutation _: some GraphMutation,
        hostProvider _: TransactionHostProvider,
    ) {
        fatalError("not implemented yet")
    }

    func graphInvalidation(from _: AnyAttribute?) {
        fatalError("not implemented yet")
    }

    func updatePreferences() -> Bool {
        fatalError("not implemented yet")
    }

    func updateRemovedState() {
        fatalError("not implemented yet")
    }

    func continueTransaction(invalidating _: AnyWeakAttribute) {
        fatalError("not implemented yet")
    }

    func continueTransaction<A>(setting _: Attribute<A>, to _: A) {
        fatalError("not implemented yet")
    }

    func continueTransaction(_: some GraphMutation) {
        fatalError("not implemented yet")
    }

    func instantiateIfNeeded() {
        fatalError("not implemented yet")
    }

    func startTransactionUpdate(id _: Int?) {
        fatalError("not implemented yet")
    }

    func finishTransactionUpdate(in _: Subgraph, postUpdate _: (Bool) -> Void, id _: Int?) {
        fatalError("not implemented yet")
    }

    func intern<A>(_: A, for _: Any.Type, id _: GraphHost.ConstantID) -> Attribute<A> {
        fatalError("not implemented yet")
    }

    func setTime(_ time: Double) {
        data.time = time
        graph.setTime(time)
    }

    func setPhase(_: _GraphInputs.Phase) {
        fatalError("not implemented yet")
    }
}

extension GraphHost {
    struct RemovedState: Equatable, Hashable, OptionSet, Sendable {
        static let hiddenForReuse: GraphHost.RemovedState = .init(rawValue: 1 << 1)
        static let unattached: GraphHost.RemovedState = .init(rawValue: 1 << 2)

        let rawValue: Int

        init(rawValue: Int) {
            self.rawValue = rawValue
        }
    }
}

extension GraphHost {
    class ConstantID {}
}

extension Transaction {
    typealias ID = String
}

protocol HostPreferenceKey {}

protocol GraphMutation {}

protocol TransactionHostProvider {}

/// What a parent host pushes into the root of a child graph: any value left `nil` is unchanged.
struct ViewGraphRootValues {
    var environment: EnvironmentValues?
    var transaction: Transaction?
    var time: Double?
    var scenePhase: ScenePhase?

    init(
        environment: EnvironmentValues? = nil, transaction: Transaction? = nil, time: Double? = nil,
        scenePhase: ScenePhase? = nil,
    ) {
        self.environment = environment
        self.transaction = transaction
        self.time = time
        self.scenePhase = scenePhase
    }
}
