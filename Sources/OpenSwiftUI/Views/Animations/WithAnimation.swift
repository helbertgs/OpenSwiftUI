//
// WithAnimation.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// Returns the result of recomputing the view's body with the given transaction as the current one.
///
/// A state change made inside `body` belongs to `transaction`.
@MainActor
public func withTransaction<Result>(_ transaction: Transaction, _ body: () throws -> Result)
    rethrows -> Result
{
    try Transaction.perform(transaction, body)
}

/// Returns the result of recomputing the view's body with `value` written at `keyPath` of the current transaction.
@MainActor
public func withTransaction<Result, V>(
    _ keyPath: WritableKeyPath<Transaction, V>, _ value: V, _ body: () throws -> Result,
) rethrows -> Result {
    var transaction = Transaction.current
    transaction[keyPath: keyPath] = value
    return try Transaction.perform(transaction, body)
}

/// Returns the result of recomputing the view's body with the given animation.
///
/// State changes made inside `body` are animated with `animation`; pass `nil` to turn animation off for them.
@MainActor
public func withAnimation<Result>(_ animation: Animation? = .default, _ body: () throws -> Result)
    rethrows -> Result
{
    var transaction = Transaction.current
    transaction.animation = animation
    return try Transaction.perform(transaction, body)
}
