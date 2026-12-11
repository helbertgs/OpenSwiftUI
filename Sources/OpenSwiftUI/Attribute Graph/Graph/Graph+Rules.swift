//
// Graph+Rules.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// What a stateful rule sees while it runs.
///
/// `value` is the rule's own state and result: it keeps what the previous evaluation left
/// and becomes the attribute's value when the rule returns.
@MainActor
struct RuleContext<V> {
    /// The rule's current value; mutate it to change the result.
    var value: V

    /// Whether this is the first evaluation.
    let isInitial: Bool

    /// The graph clock at evaluation time.
    let time: Double

    /// The transaction under which the evaluation was triggered.
    let transaction: Transaction

    fileprivate var requestedDeadline: Double?
    fileprivate let lastSeen: LastSeen

    fileprivate final class LastSeen {
        var values: [UInt32: Any] = [:]
    }

    /// Asks the graph to run this rule again no later than `deadline` (graph clock seconds).
    mutating func requestUpdate(at deadline: Double) {
        requestedDeadline = min(requestedDeadline ?? deadline, deadline)
    }

    /// Reads `attribute` and tells whether it changed since this rule last read it.
    ///
    /// The first read always reports a change.
    func changedValue<T: Equatable>(of attribute: Attribute<T>) -> (value: T, changed: Bool) {
        let current = attribute.wrappedValue
        let previous = lastSeen.values[attribute.index] as? T
        lastSeen.values[attribute.index] = current
        return (current, previous != current)
    }
}

extension Graph {
    // MARK: - Rules with state

    /// Creates a rule that keeps state between evaluations.
    ///
    /// - Parameters:
    ///   - name: A debug name.
    ///   - initial: The value before the first evaluation.
    ///   - body: Runs on every evaluation; mutate `context.value` to produce the result.
    @discardableResult
    func statefulRule<V>(
        name: String? = nil, initial: V, _ body: @escaping (inout RuleContext<V>) -> Void,
    ) -> Attribute<V> {
        let seen = RuleContext<V>.LastSeen()
        var state = initial
        var isInitial = true
        var attribute: Attribute<V>!
        attribute = rule(name: name ?? "stateful \(V.self)") { [unowned self] in
            // Reading the clock makes the rule a dependent of `setTime(_:)`.
            let now = timeAttribute.wrappedValue
            var context = RuleContext(
                value: state, isInitial: isInitial, time: now, transaction: currentTransaction,
                requestedDeadline: nil, lastSeen: seen,
            )
            body(&context)
            isInitial = false
            state = context.value
            deadlines[attribute.index] = context.requestedDeadline
            return context.value
        }
        return attribute
    }

    // MARK: - Time and deadlines

    /// The earliest time a rule asked to run again, or `nil` when nothing is waiting.
    var nextUpdate: Double? { deadlines.values.min() }

    /// Moves the clock. Rules that read the clock become dirty; deadlines that were reached are cleared.
    func setTime(_ newTime: Double) {
        guard newTime != time else { return }
        time = newTime
        timeAttribute.wrappedValue = newTime
        for (index, deadline) in deadlines where deadline <= newTime {
            deadlines[index] = nil
            if !isFree(index) { storage(at: index).isDirty = true }
        }
    }

    // MARK: - Transactions

    /// Runs `mutation` now under `transaction`.
    func perform(_ transaction: Transaction, _ mutation: () -> Void) {
        let previous = currentTransaction
        currentTransaction = transaction
        defer { currentTransaction = previous }
        mutation()
    }

    /// Queues `mutation` to run at the start of the next ``update()``.
    func enqueue(_ transaction: Transaction, _ mutation: @escaping () -> Void) {
        queuedTransactions.append((transaction, mutation))
        onNeedsUpdate?()
    }

    /// Applies the queued mutations in order, each under its own transaction.
    ///
    /// - Returns: Whether any mutation was applied.
    @discardableResult
    func update() -> Bool {
        guard !queuedTransactions.isEmpty else { return false }
        let queue = queuedTransactions
        queuedTransactions = []
        for entry in queue { perform(entry.transaction, entry.mutation) }
        return true
    }
}
