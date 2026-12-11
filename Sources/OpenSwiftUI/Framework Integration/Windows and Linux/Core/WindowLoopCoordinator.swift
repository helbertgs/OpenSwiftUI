//
// WindowLoopCoordinator.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// A window the frame loop drives.
@MainActor
protocol WindowLoopWindow: AnyObject {
    /// Whether the window is on screen and has not been asked to close.
    var isOpen: Bool { get }

    /// Handles a close request: a window that was asked to close is destroyed.
    func update()

    /// Renders the window's views that asked for a new frame, and presents the frame.
    func displayIfNeeded()
}

/// Runs the frame loop of the application.
///
/// The loop sleeps in `WindowSystem.waitEvents(timeout:)` and renders only after a wake-up, so an idle window uses no CPU. A host that needs a
/// new frame calls `WindowSystem.postEmptyEvent()` (``_HostingView/invalidate()``). There is no timer and no sleep: the swap interval
/// paces animation, and without an invalidation nothing is drawn. When the last window closes the loop ends and the coordinator
/// gives its ownership of GLFW back, which terminates GLFW when no window holds it either.
@MainActor
final class WindowLoopCoordinator {
    private let platform: Windowing.GLFW.Platform

    /// The windows the loop drives. Closed windows are dropped after each wake-up.
    private(set) var windows: [any WindowLoopWindow] = []

    /// How many wake-ups the loop processed.
    private(set) var wakeUpCount = 0

    /// Called once per wake-up, before the windows are updated and drawn: the place where window state is committed.
    var onWakeUp: (() -> Void)?

    /// How long the loop may sleep: seconds until the next deadline of an animation, or `nil` to sleep until an event comes.
    var timeout: (() -> Double?)?

    init(platform: Windowing.GLFW.Platform = .shared) {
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
        platform.system.waitEvents(timeout: timeout?())
        wakeUpCount += 1
        onWakeUp?()
        for window in windows {
            window.update()
        }
        for window in windows where window.isOpen {
            window.displayIfNeeded()
        }
        windows.removeAll { !$0.isOpen }
    }
}
