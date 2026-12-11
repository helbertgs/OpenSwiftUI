//
// ReexportAmbiguityTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenCombine
import OpenSwiftUI
import Testing

/// This file imports both modules on purpose: the typealiases `OpenSwiftUI.ObservableObject` and
/// `OpenSwiftUI.Published` are only kept while the plain names below stay unambiguous (Q-14).
private final class Model: ObservableObject {
    @Published var count = 0
}

@Suite("ReexportAmbiguity")
struct ReexportAmbiguityTests {
    @Test @MainActor func `both imports resolve the same plain names`() {
        let model = Model()
        nonisolated(unsafe) var announcements = 0
        let cancellable = model.objectWillChange.sink { _ in announcements += 1 }

        model.count = 1

        #expect(announcements == 1)
        cancellable.cancel()
    }

    @Test func `the typealias is the same protocol`() {
        func viaOpenSwiftUI(_: some OpenSwiftUI.ObservableObject) -> Bool { true }
        func viaOpenCombine(_: some OpenCombine.ObservableObject) -> Bool { true }

        #expect(viaOpenSwiftUI(Model()) && viaOpenCombine(Model()))
    }
}
