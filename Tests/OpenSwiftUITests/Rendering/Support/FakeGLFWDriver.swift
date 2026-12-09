//
// FakeGLFWDriver.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI

/// A GLFW driver that records calls and needs no display.
@MainActor
final class FakeGLFWDriver : GLFWPlatformDriver {

    var initializeCalls = 0
    var terminateCalls = 0
    var initializeSucceeds = true
    var loaderSucceeds = true
    var error: String?

    /// Window creation attempts. Each holds the hints set since the last `defaultWindowHints()`.
    var attempts: [[Int: Int]] = []
    /// Called once per creation attempt with the hints of that attempt. Returns whether the window is created.
    var createsWindow: ([Int: Int]) -> Bool = { _ in true }

    private var hints: [Int: Int] = [:]

    func initialize() -> Bool {
        initializeCalls += 1
        if !initializeSucceeds { error = "init failed" }
        return initializeSucceeds
    }

    func terminate() {
        terminateCalls += 1
    }

    var lastErrorMessage: String? { error }

    func defaultWindowHints() {
        hints = [:]
    }

    func windowHint(_ hint: Int, _ value: Int) {
        hints[hint] = value
    }

    func createWindow(width: Int, height: Int, title: String) -> OpaquePointer? {
        attempts.append(hints)
        guard createsWindow(hints) else {
            error = "no such visual"
            return nil
        }
        return OpaquePointer(bitPattern: 0x10)
    }

    func makeCurrentAndLoadGL(_ window: OpaquePointer) -> Bool {
        loaderSucceeds
    }
}
