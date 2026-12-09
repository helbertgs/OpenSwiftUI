//
// FakeGLFWContextDriver.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI

/// A context driver that tracks which fake window is current and logs what the code under test does.
@MainActor
final class FakeGLFWContextDriver : GLFWContextDriver {

    /// Pointers that stand for windows. They are never dereferenced.
    static let a = OpaquePointer(bitPattern: 0xA0)!
    static let b = OpaquePointer(bitPattern: 0xB0)!

    private(set) var current: OpaquePointer?
    var switchesSucceed = true
    private(set) var makeCurrentCalls = 0
    private(set) var destroyed: [OpaquePointer] = []

    /// Shared with ``RecordingWindowResources`` so the relative order of calls can be checked.
    var log: [String] = []

    init(current: OpaquePointer? = nil) {
        self.current = current
    }

    func currentContext() -> OpaquePointer? { current }

    func makeContextCurrent(_ window: OpaquePointer?) {
        makeCurrentCalls += 1
        log.append("makeCurrent \(window.map { String(UInt(bitPattern: $0), radix: 16) } ?? "nil")")
        if switchesSucceed { current = window }
    }

    func destroyWindow(_ window: OpaquePointer) {
        log.append("destroyWindow")
        destroyed.append(window)
        if current == window { current = nil }
    }
}

/// Window resources that log the order of the deletions.
@MainActor
final class RecordingWindowResources : GLWindowResources {
    let driver: FakeGLFWContextDriver

    init(driver: FakeGLFWContextDriver) {
        self.driver = driver
    }

    func invalidateShaders() { driver.log.append("shaders") }
    func deleteTextures() { driver.log.append("textures") }
    func deleteFramebuffers() { driver.log.append("fbos") }
    func deleteBatches() { driver.log.append("batches") }
}
