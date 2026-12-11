//
// ObservationTracker.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

#if canImport(Observation)
    import Observation

    /// Makes a node's `body` rule depend on the `@Observable` properties it reads.
    ///
    /// `body` runs inside `withObservationTracking`; when a property that was read changes, `onChange`
    /// bumps ``version``, which the rule also reads, so the rule is dirty on the next read and tracks again.
    @MainActor
    final class ObservationTracker {
        private let version: Attribute<Int>

        init(graph: Graph) {
            version = graph.input(name: "observation", 0)
        }

        /// Evaluates `body`, recording the observable properties it reads.
        func track<Result>(_ body: () -> Result) -> Result {
            _ = version.wrappedValue
            let version = version
            return withObservationTracking(body) {
                // The change announcement runs on the thread that mutated the property.
                MainActor.assumeIsolated { version.wrappedValue &+= 1 }
            }
        }
    }
#endif
