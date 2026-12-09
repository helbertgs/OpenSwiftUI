//
// GLFWWindowLifecycleTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
@testable import OpenSwiftUI

@MainActor
@Suite("GLFWWindowLifecycle")
struct GLFWWindowLifecycleTests {
    typealias Fake = FakeGLFWContextDriver

    @Test func selectsTheWindowBeforeDeletingAndDestroysAfterwards() {
        let driver = Fake(current: Fake.b)
        let resources = RecordingWindowResources(driver: driver)

        let deleted = GLFWWindowTeardown(driver: driver).destroy(Fake.a, resources: [resources])

        #expect(deleted)
        #expect(driver.log.first?.hasPrefix("makeCurrent") == true)
        #expect(driver.log.dropFirst().prefix(4) == ["shaders", "textures", "fbos", "batches"])
        #expect(driver.log[5] == "destroyWindow")
        #expect(driver.destroyed == [Fake.a])
    }

    @Test func restoresTheContextThatWasCurrent() {
        let driver = Fake(current: Fake.b)

        GLFWWindowTeardown(driver: driver).destroy(Fake.a, resources: [])

        #expect(driver.current == Fake.b)
    }

    @Test func leavesNoContextCurrentWhenTheDestroyedWindowWasCurrent() {
        let driver = Fake(current: Fake.a)

        GLFWWindowTeardown(driver: driver).destroy(Fake.a, resources: [])

        #expect(driver.current == nil)
        #expect(driver.makeCurrentCalls == 0)
    }

    @Test func skipsTheDeletionsButStillDestroysWhenTheContextCannotBeSelected() {
        let driver = Fake(current: Fake.b)
        driver.switchesSucceed = false
        let resources = RecordingWindowResources(driver: driver)

        let deleted = GLFWWindowTeardown(driver: driver).destroy(Fake.a, resources: [resources])

        #expect(deleted == false)
        #expect(driver.log.contains("shaders") == false)
        #expect(driver.destroyed == [Fake.a])
    }
}
