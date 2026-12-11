//
// WindowSystem.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// The port to the platform's window system (ADR 0002, section 5.5).
///
/// One implementation per system: `Windowing.GLFW.System` for production, `FakeWindowSystem` for tests.
/// The framework never calls GLFW directly; it talks to this protocol, in `Int`, `Double` and `Bool`.
@MainActor
package protocol WindowSystem: AnyObject {
    // MARK: Life cycle

    /// Starts the system. Returns `false` when it could not start.
    func initialize() -> Bool

    /// Stops the system. Windows still open are destroyed first by the caller.
    func terminate()

    /// The last error the system reported, if any.
    var lastErrorMessage: String? { get }

    // MARK: Windows

    /// Creates a window. Returns `nil` when the system refuses.
    func createWindow(_ request: WindowRequest) -> WindowHandle?

    func destroyWindow(_ window: WindowHandle)

    func setTitle(_ title: String, of window: WindowHandle)

    func setPosition(_ x: Int, _ y: Int, of window: WindowHandle)

    func setSize(_ width: Int, _ height: Int, of window: WindowHandle)

    /// Limits the size the person can resize the window to. `nil` removes a limit.
    func setSizeLimits(
        min: (width: Int, height: Int)?, max: (width: Int, height: Int)?, of window: WindowHandle,
    )

    func setAttribute(_ attribute: WindowAttribute, _ value: Bool, of window: WindowHandle)

    func setCursor(_ style: CursorStyle, of window: WindowHandle)

    /// The window as the system sees it now.
    func geometry(of window: WindowHandle) -> WindowGeometry

    /// Whether the person (or the program) asked the window to close.
    func shouldClose(_ window: WindowHandle) -> Bool

    func setShouldClose(_ value: Bool, of window: WindowHandle)

    // MARK: Graphics context (transitional)

    //
    // These belong to `RenderSurface` (ADR 0002, section 20.3) and leave this protocol with it.

    /// The window whose context is current on this thread.
    func currentContext() -> WindowHandle?

    /// Makes the context of `window` current, or releases the current one when `window` is `nil`.
    func makeContextCurrent(_ window: WindowHandle?)

    /// Shows what was drawn.
    func swapBuffers(of window: WindowHandle)

    func setSwapInterval(_ interval: Int)

    // MARK: Monitors

    func displays() -> [DisplayInfo]

    // MARK: Event loop

    /// Blocks until an event arrives or `timeout` seconds pass (`nil` waits indefinitely).
    func waitEvents(timeout: Double?)

    /// Wakes `waitEvents`. Safe to call from any thread.
    nonisolated func postEmptyEvent()

    /// Sets who receives the events of `window`. `nil` stops the delivery.
    func setEventSink(_ sink: any WindowEventSink?, for window: WindowHandle)
}
