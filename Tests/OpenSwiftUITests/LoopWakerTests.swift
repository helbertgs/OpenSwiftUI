//
// LoopWakerTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
@testable import OpenSwiftUI
import Synchronization
import Testing

struct LoopWakerTests {
    @Test func `wake calls the platform while running`() {
        let posts = Atomic<Int>(0)
        let waker = LoopWaker { posts.add(1, ordering: .relaxed) }

        waker.wake()
        waker.wake()

        let count = posts.load(ordering: .relaxed)
        #expect(count == 2)
        #expect(waker.isRunning)
    }

    @Test func `wake after close does not call the platform`() {
        let posts = Atomic<Int>(0)
        let waker = LoopWaker { posts.add(1, ordering: .relaxed) }

        waker.close()
        waker.wake()

        let count = posts.load(ordering: .relaxed)
        #expect(count == 0)
        #expect(!waker.isRunning)
    }

    @Test func `close is idempotent`() {
        let waker = LoopWaker {}
        waker.close()
        waker.close()
        #expect(!waker.isRunning)
    }

    @Test func `close waits for A call in progress`() async {
        let inside = Atomic<Bool>(false)
        let closedWhileInside = Atomic<Bool>(false)
        let waker = LoopWaker {
            inside.store(true, ordering: .sequentiallyConsistent)
            // Give `close()` time to try to enter while this call still holds the lock.
            Thread.sleep(forTimeInterval: 0.05)
            inside.store(false, ordering: .sequentiallyConsistent)
        }

        async let waking: Void = Task.detached { waker.wake() }.value
        while !inside.load(ordering: .sequentiallyConsistent) { await Task.yield() }
        waker.close()
        closedWhileInside.store(inside.load(ordering: .sequentiallyConsistent), ordering: .sequentiallyConsistent)
        await waking

        let wasInside = closedWhileInside.load(ordering: .sequentiallyConsistent)
        #expect(!wasInside, "close() returned only after the wake call finished")
    }

    @Test func `concurrent wakes and close never post after close`() async {
        let closed = Atomic<Bool>(false)
        let postedAfterClose = Atomic<Int>(0)
        let waker = LoopWaker {
            if closed.load(ordering: .sequentiallyConsistent) { postedAfterClose.add(1, ordering: .relaxed) }
        }

        await withTaskGroup(of: Void.self) { group in
            for _ in 0 ..< 8 {
                group.addTask { for _ in 0 ..< 500 { waker.wake() } }
            }
            group.addTask {
                waker.close()
                closed.store(true, ordering: .sequentiallyConsistent)
            }
        }

        let late = postedAfterClose.load(ordering: .relaxed)
        #expect(late == 0)
    }
}
