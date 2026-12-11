//
// LoopWaker.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Synchronization

/// Wakes the event loop from any thread, and stops doing so once the loop is closed.
///
/// `wake()` calls `postEmptyEvent` **while holding the lock**, and `close()` takes the same lock
/// before marking the waker closed. So `close()` waits for a call in progress, and after it returns
/// `wake()` does nothing: the platform is never poked during or after its termination (ADR 0002, D-35).
final class LoopWaker: Sendable {
    private enum State {
        case running
        case closed
    }

    private let state = Mutex<State>(.running)
    private let postEmptyEvent: @Sendable () -> Void

    /// - Parameter postEmptyEvent: Posts an empty event to the loop (`glfwPostEmptyEvent` for GLFW).
    init(postEmptyEvent: @escaping @Sendable () -> Void) {
        self.postEmptyEvent = postEmptyEvent
    }

    /// Wakes the loop. Does nothing after ``close()``.
    func wake() {
        state.withLock { state in
            if state == .running { postEmptyEvent() }
        }
    }

    /// Whether the waker still wakes the loop.
    var isRunning: Bool {
        state.withLock { $0 == .running }
    }

    /// Stops waking the loop. Call it before terminating the platform.
    func close() {
        state.withLock { $0 = .closed }
    }
}
