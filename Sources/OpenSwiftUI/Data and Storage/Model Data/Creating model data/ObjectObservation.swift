//
// ObjectObservation.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenCombine

/// Turns an `ObservableObject`'s `objectWillChange` into a graph input that the node's `body` rule reads.
///
/// Reading ``version`` inside the rule makes the node depend on the object; every announcement bumps it, which
/// marks the rule dirty. ``observe(_:)`` resubscribes when the node is handed a different object.
@MainActor
final class ObjectObservation {
    /// Bumped on every `objectWillChange`.
    let version: Attribute<Int>

    private var cancellable: AnyCancellable?
    private weak var observed: AnyObject?

    init(graph: Graph) {
        version = graph.input(name: "objectWillChange", 0)
    }

    /// Subscribes to `object`, replacing the subscription to the previous object.
    func observe(_ object: some OpenCombine.ObservableObject) {
        if observed === object { return }
        cancellable?.cancel()
        observed = object
        let version = version
        cancellable = object.objectWillChange.sink { _ in
            MainActor.assumeIsolated { version.wrappedValue &+= 1 }
        }
    }

    /// Makes the reading rule depend on the object. Call it from inside the rule.
    func track() {
        _ = version.wrappedValue
    }

    /// Cancels the subscription.
    func destroy() {
        cancellable?.cancel()
        cancellable = nil
        observed = nil
    }
}
