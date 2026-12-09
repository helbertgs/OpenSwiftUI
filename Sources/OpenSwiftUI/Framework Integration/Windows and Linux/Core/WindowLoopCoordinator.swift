//
// WindowLoopCoordinator.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency
import OpenGLFW

/// A window the frame loop drives.
@MainActor
protocol WindowLoopWindow : AnyObject {

    /// Whether the window is on screen and has not been asked to close.
    var isOpen: Bool { get }

    /// Handles a close request: a window that was asked to close is destroyed.
    func update()

    /// Renders the window's views that asked for a new frame, and presents the frame.
    func displayIfNeeded()
}

/// How the loop sleeps until something happens, behind a seam so tests do not need GLFW.
@MainActor
protocol WindowLoopDriver {

    /// Blocks until an event arrives (a user event, or `glfwPostEmptyEvent()` from an invalidation), then processes it.
    func waitEvents()
}

/// Connects the loop to the real GLFW.
@MainActor
struct GLFWWindowLoopDriver : WindowLoopDriver {
    func waitEvents() {
        glfwWaitEvents()
    }
}

/// Runs the frame loop of the application.
///
/// The loop sleeps in `glfwWaitEvents()` and renders only after a wake-up, so an idle window uses no CPU. A host that needs a
/// new frame calls `glfwPostEmptyEvent()` (``_HostingView/invalidate()``). There is no timer and no sleep: the swap interval
/// paces animation, and without an invalidation nothing is drawn. When the last window closes the loop ends and the coordinator
/// gives its ownership of GLFW back, which terminates GLFW when no window holds it either.
@MainActor
final class WindowLoopCoordinator {

    private let driver: any WindowLoopDriver
    private let platform: GLFWPlatform

    /// The windows the loop drives. Closed windows are dropped after each wake-up.
    private(set) var windows: [any WindowLoopWindow] = []

    /// How many wake-ups the loop processed.
    private(set) var wakeUpCount = 0

    init(driver: any WindowLoopDriver = GLFWWindowLoopDriver(), platform: GLFWPlatform = .shared) {
        self.driver = driver
        self.platform = platform
    }

    /// Starts driving `window`.
    func add(_ window: any WindowLoopWindow) {
        guard !windows.contains(where: { $0 === window }) else { return }
        windows.append(window)
    }

    /// Whether at least one window is open.
    var hasOpenWindows: Bool {
        windows.contains { $0.isOpen }
    }

    /// Waits for events and renders until the last window closes. Returns at once when no window is open.
    func run() {
        guard hasOpenWindows else { return }
        // The loop's own ownership keeps GLFW alive while the last window is being destroyed.
        let owns = (try? platform.acquire()) != nil
        defer { if owns { platform.release() } }
        while hasOpenWindows {
            runOnce()
        }
    }

    /// One wake-up: waits for an event, closes the windows that were asked to, and renders the ones that need a frame.
    func runOnce() {
        driver.waitEvents()
        wakeUpCount += 1
        for window in windows {
            window.update()
        }
        for window in windows where window.isOpen {
            window.displayIfNeeded()
        }
        windows.removeAll { !$0.isOpen }
    }
}
