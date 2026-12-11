//
// Transaction.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 01, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

/// The context of the current state-processing update.
///
/// Use a transaction to pass an animation between views in a view hierarchy.
/// The root transaction for a state change comes from the binding that changed, plus any global values set by calling `withTransaction(_:_:)` or `withAnimation(_:_:)`.
public struct Transaction {
    // MARK: - Managing animations

    var plist: PropertyList

    // MARK: - Creating a transaction

    public init() {
        plist = PropertyList()
    }

    init(plist: PropertyList) {
        self.plist = plist
    }

    /// Accesses the value for the given `TransactionKey`.
    public subscript<K: TransactionKey>(key: K.Type) -> K.Value {
        get { plist[key] }
        set { plist[key] = newValue }
    }

    var isEmpty: Bool { plist.isEmpty }

    // MARK: - Reading and writing the standard values

    /// Creates a transaction with an animation.
    public init(animation: Animation?) {
        self.init()
        self.animation = animation
    }

    /// The animation to apply to the changes of this update, or `nil` for none.
    public var animation: Animation? {
        get { self[AnimationKey.self] }
        set { self[AnimationKey.self] = newValue }
    }

    /// A Boolean value that indicates whether views ignore the animation of this transaction.
    ///
    /// Use it to turn animations off for part of a hierarchy: it wins over ``animation``.
    public var disablesAnimations: Bool {
        get { self[DisablesAnimationsKey.self] }
        set { self[DisablesAnimationsKey.self] = newValue }
    }

    /// A Boolean value that indicates whether the transaction is part of a continuous interaction, such as a drag.
    public var isContinuous: Bool {
        get { self[IsContinuousKey.self] }
        set { self[IsContinuousKey.self] = newValue }
    }

    /// A Boolean value that indicates whether animations started by this transaction track the velocity of the interaction.
    public var tracksVelocity: Bool {
        get { self[TracksVelocityKey.self] }
        set { self[TracksVelocityKey.self] = newValue }
    }

    // MARK: - The current transaction

    /// The transactions of the `withTransaction` and `withAnimation` blocks that are running, innermost last.
    @MainActor private static var stack: [Transaction] = []

    /// The transaction a state change made now belongs to: the innermost `withTransaction` block, or an empty transaction.
    @MainActor static var current: Transaction { stack.last ?? Transaction() }

    /// Runs `body` with `transaction` as the current transaction.
    @MainActor static func perform<Result>(_ transaction: Transaction, _ body: () throws -> Result)
        rethrows -> Result
    {
        stack.append(transaction)
        defer { stack.removeLast() }
        return try body()
    }
}
