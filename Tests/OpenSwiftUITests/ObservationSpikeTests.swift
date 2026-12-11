//
// ObservationSpikeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

#if canImport(Observation)
    import Observation
    import Testing

    /// Deliberately does not import OpenSwiftUI: the spike answers whether the toolchain
    /// supports `@Observable` and `withObservationTracking` (ADR 0002, Q-13).
    @Observable
    private final class Counter {
        var value = 0
        var untracked = 0
    }

    @Suite("ObservationSpike")
    struct ObservationSpikeTests {
        @Test func `tracking fires once when A read property changes`() {
            let counter = Counter()
            nonisolated(unsafe) var fired = 0

            withObservationTracking {
                _ = counter.value
            } onChange: {
                fired += 1
            }

            counter.value = 1
            counter.value = 2

            #expect(fired == 1, "onChange is one-shot")
        }

        @Test func `tracking ignores properties that were not read`() {
            let counter = Counter()
            nonisolated(unsafe) var fired = 0

            withObservationTracking {
                _ = counter.value
            } onChange: {
                fired += 1
            }

            counter.untracked = 5

            #expect(fired == 0)
        }
    }
#endif
