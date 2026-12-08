//
// LRUCache.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Synchronization

/// A thread-safe cache that keeps at most `limit` entries and drops the least recently used one first.
///
/// It backs the flattened-path and stroke-outline caches. Lookups count as uses, and every entry records its hits.
final class LRUCache<Key: Hashable & Sendable, Value: Sendable>: Sendable {

    private struct Entry {
        var value: Value
        var lastUse: Int
        var hits: Int
    }

    private struct State {
        var entries: [Key: Entry] = [:]
        var tick = 0
    }

    /// The most entries the cache keeps.
    let limit: Int

    private let state = Mutex(State())

    init(limit: Int = 256) {
        precondition(limit > 0, "An LRU cache needs room for at least one entry.")
        self.limit = limit
    }

    /// The number of stored entries.
    var count: Int {
        state.withLock { $0.entries.count }
    }

    /// How many times the entry for `key` was read, or `nil` if it is not stored.
    func hitCount(for key: Key) -> Int? {
        state.withLock { $0.entries[key]?.hits }
    }

    /// Returns the stored value and marks it as recently used.
    func value(for key: Key) -> Value? {
        state.withLock { state in
            guard state.entries[key] != nil else { return nil }
            state.tick += 1
            state.entries[key]!.lastUse = state.tick
            state.entries[key]!.hits += 1
            return state.entries[key]!.value
        }
    }

    /// Stores `value`, evicting the least recently used entries beyond the limit.
    func store(_ value: Value, for key: Key) {
        state.withLock { state in
            state.tick += 1
            state.entries[key] = Entry(value: value, lastUse: state.tick, hits: 0)
            while state.entries.count > limit, let oldest = state.entries.min(by: { $0.value.lastUse < $1.value.lastUse }) {
                state.entries.removeValue(forKey: oldest.key)
            }
        }
    }

    /// Removes every entry.
    func removeAll() {
        state.withLock { $0.entries.removeAll() }
    }
}
