//
// DisplayList+Identity.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Synchronization

extension DisplayList {

    /// A stable name for one item, used to match items between two recordings.
    struct Identity : Hashable, Sendable {

        /// The identity value.
        public var value: Int

        /// Creates an identity with an explicit value.
        public init(value: Int) {
            self.value = value
        }

        private static let counter = Atomic<Int>(0)

        /// Returns an identity that no earlier call returned. Safe from any thread.
        public static func next() -> Identity {
            Identity(value: counter.add(1, ordering: .relaxed).newValue)
        }
    }
}
