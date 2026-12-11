//
// WindowLoopSleeperTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

/// OCG's `WindowLoopSleeperTests` tested a sleeper that slept between frames to limit the frame rate.
///
/// OpenSwiftUI dropped the sleeper. The loop blocks in `glfwWaitEvents()`, so an idle window uses no CPU without any timing code,
/// and animation is paced by the swap interval (`glfwSwapInterval(1)`) and, from F9, by the view graph's next update time. A sleep
/// would only add latency after an event. What remains to test is that the loop never delays or spins: one wake-up, one wait.
@MainActor
@Suite("WindowLoopSleeper")
struct WindowLoopSleeperTests {
    @Test func `the loop waits once for every wake up and does not spin`() {
        let window = FakeLoopWindow()
        let driver = ScriptedLoopDriver([{}, { window.needsDisplay = true }, { window.closeRequested = true }])
        let loop = WindowLoopCoordinator(platform: driver.platform)
        loop.add(window)

        loop.run()

        #expect(driver.waits == 3)
        #expect(loop.wakeUpCount == 3)
    }
}
