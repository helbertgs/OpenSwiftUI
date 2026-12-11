//
// WindowManagerRig.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI

/// A window manager on a `FakeWindowSystem`: nothing reaches GLFW.
@MainActor
final class WindowManagerRig {
    let system = FakeWindowSystem()
    let platform: Windowing.GLFW.Platform
    let loop: WindowLoopCoordinator
    let manager: WindowManager

    init() {
        platform = Windowing.GLFW.Platform(system: system)
        loop = WindowLoopCoordinator(platform: platform)
        manager = WindowManager(platform: platform, loop: loop)
    }

    /// Makes every wait of the loop find a close request on every window, so `run()` returns.
    func closeEveryWindowWhenTheLoopWaits() {
        system.onWaitEvents = { [unowned self] _ in
            for instance in manager.instances { system.setShouldClose(true, of: instance.window.handle) }
        }
    }

    /// The calls that touch the window system after `index`, to check order.
    func calls(after index: Int) -> ArraySlice<FakeWindowSystem.Call> {
        system.calls.dropFirst(index)
    }
}
