//
// FakeSceneWindowDriver.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI

/// A window that stays open and records what it was given.
@MainActor
final class FakeSceneWindow : WindowLoopWindow {
    let title: String
    let size: Size3D
    let host: _View
    var isOpen = true

    init(title: String, size: Size3D, host: _View) {
        self.title = title
        self.size = size
        self.host = host
    }

    func update() {}
    func displayIfNeeded() {}
}

/// A window driver that makes no GLFW window: it records the windows it was asked for.
@MainActor
final class FakeSceneWindowDriver : SceneWindowDriver {
    private(set) var windows: [FakeSceneWindow] = []
    var failure: (any Swift.Error)?
    /// Whether the windows are closed as soon as they are made, so a loop that runs them returns at once.
    var opensClosed = false

    func makeWindow(title: String, size: Size3D, host: _View) throws -> any WindowLoopWindow {
        if let failure { throw failure }
        let window = FakeSceneWindow(title: title, size: size, host: host)
        window.isOpen = !opensClosed
        windows.append(window)
        return window
    }
}

/// A loop driver that must never be waited on (tests that only open windows).
@MainActor
struct NeverWaitingLoopDriver : WindowLoopDriver {
    func waitEvents() { fatalError("the loop was not expected to wait") }
}
