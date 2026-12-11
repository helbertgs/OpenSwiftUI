//
// WithAnimationTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("withAnimation and withTransaction")
struct WithAnimationTests {
    @Test func `with animation sets the current animation for the block only`() {
        #expect(Transaction.current.animation == nil)
        let inside = withAnimation(.default) { Transaction.current.animation != nil }
        #expect(inside)
        #expect(Transaction.current.animation == nil)
    }

    @Test func `with animation nil turns the animation off inside an animated block`() {
        let result = withAnimation(.default) {
            withAnimation(nil) { Transaction.current.animation == nil }
        }
        #expect(result)
    }

    @Test func `with transaction runs the block under the transaction and returns its result`() {
        var transaction = Transaction()
        transaction.isContinuous = true
        let value = withTransaction(transaction) { (Transaction.current.isContinuous, 7) }
        #expect(value.0 && value.1 == 7)
        #expect(!Transaction.current.isContinuous)
    }

    @Test func `the key path form changes one value and keeps the rest`() {
        let seen = withAnimation(.default) {
            withTransaction(\.tracksVelocity, true) { (Transaction.current.tracksVelocity, Transaction.current.animation != nil) }
        }
        #expect(seen.0 && seen.1)
    }

    @Test func `the current transaction is restored when the block throws`() {
        struct Failure: Swift.Error {}
        #expect(throws: Failure.self) {
            try withAnimation(.default) { throw Failure() }
        }
        #expect(Transaction.current.animation == nil)
    }
}
