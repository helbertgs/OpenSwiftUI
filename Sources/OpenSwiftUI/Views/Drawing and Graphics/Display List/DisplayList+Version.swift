//
// DisplayList+Version.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Synchronization

extension DisplayList {

    /// A monotonically increasing stamp, used to tell whether recorded content changed.
    struct Version : Comparable, Hashable, Sendable {

        /// The stamp value.
        public var value: Int

        /// Creates a version with an explicit value.
        public init(value: Int) {
            self.value = value
        }

        private static let counter = Atomic<Int>(0)

        /// Returns a version greater than every version returned before. Safe from any thread.
        public static func next() -> Version {
            Version(value: counter.add(1, ordering: .relaxed).newValue)
        }

        public static func < (lhs: Version, rhs: Version) -> Bool {
            lhs.value < rhs.value
        }
    }
}
