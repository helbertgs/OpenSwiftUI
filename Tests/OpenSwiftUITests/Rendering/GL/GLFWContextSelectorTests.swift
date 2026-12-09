//
// GLFWContextSelectorTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
@testable import OpenSwiftUI

@MainActor
@Suite("GLFWContextSelector")
struct GLFWContextSelectorTests {
    typealias Fake = FakeGLFWContextDriver

    @Test func switchesWhenAnotherWindowIsCurrent() throws {
        let driver = Fake(current: Fake.a)
        let selector = GLFWContextSelector(driver: driver)

        try selector.select(Fake.b)

        #expect(driver.current == Fake.b)
        #expect(driver.makeCurrentCalls == 1)
    }

    @Test func doesNotSwitchWhenTheWindowIsCurrent() throws {
        let driver = Fake(current: Fake.a)
        let selector = GLFWContextSelector(driver: driver)

        try selector.select(Fake.a)
        try selector.select(Fake.a)

        #expect(driver.makeCurrentCalls == 0)
        #expect(selector.switchCount == 0)
    }

    @Test func alternatingWindowsSwitchesOnEveryChangeOnly() throws {
        let driver = Fake()
        let selector = GLFWContextSelector(driver: driver)

        for window in [Fake.a, Fake.a, Fake.b, Fake.b, Fake.a] {
            try selector.select(window)
        }

        #expect(driver.makeCurrentCalls == 3)
        #expect(selector.switchCount == 3)
    }

    @Test func switchesWhenNoContextIsCurrent() throws {
        let driver = Fake(current: nil)
        try GLFWContextSelector(driver: driver).select(Fake.a)
        #expect(driver.current == Fake.a)
    }

    @Test func reportsAFailedSwitch() {
        let driver = Fake(current: Fake.a)
        driver.switchesSucceed = false
        let selector = GLFWContextSelector(driver: driver)

        #expect(throws: GLFWContextSelectionError.selectionFailed) {
            try selector.select(Fake.b)
        }
        #expect(driver.current == Fake.a)
    }
}
