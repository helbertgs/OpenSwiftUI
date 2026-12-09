//
// DisplayList+Equivalence.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension DisplayList {

    /// Whether `other` draws the same thing, ignoring the `version`, `identity` and `seed` that every recording
    /// stamps anew.
    ///
    /// `==` compares those stamps too, so two recordings of the same view are never `==`. The view graph uses
    /// this to bump its version only when the picture changes, and tests use it to compare lists.
    func isEquivalent(to other: DisplayList) -> Bool {
        guard items.count == other.items.count else { return false }
        return zip(items, other.items).allSatisfy { $0.isEquivalent(to: $1) }
    }
}

extension DisplayList.Item {

    func isEquivalent(to other: DisplayList.Item) -> Bool {
        guard frame == other.frame else { return false }
        switch (value, other.value) {
        case (.empty, .empty):
            return true
        case (.content(let a), .content(let b)):
            return a.value == b.value
        case (.effect(let a, let listA), .effect(let b, let listB)):
            return a.isEquivalent(to: b) && listA.isEquivalent(to: listB)
        default:
            return false
        }
    }
}

extension DisplayList.Effect {

    func isEquivalent(to other: DisplayList.Effect) -> Bool {
        if case .mask(let a, let optionsA) = self, case .mask(let b, let optionsB) = other {
            return optionsA == optionsB && a.isEquivalent(to: b)
        }
        return self == other
    }
}
