//
// GLFWPlatformTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenGLFW
import Testing
@testable import OpenSwiftUI

@MainActor
@Suite("GLFWPlatform")
struct GLFWPlatformTests {

    @Test func acquireTwiceAndReleaseTwiceTerminatesOnce() throws {
        let driver = FakeGLFWDriver()
        let platform = GLFWPlatform(driver: driver)

        try platform.acquire()
        try platform.acquire()
        #expect(driver.initializeCalls == 1)

        platform.release()
        #expect(driver.terminateCalls == 0)
        platform.release()
        #expect(driver.terminateCalls == 1)
    }

    @Test func extraReleaseDoesNothing() {
        let driver = FakeGLFWDriver()
        let platform = GLFWPlatform(driver: driver)

        platform.release()

        #expect(driver.terminateCalls == 0)
        #expect(platform.ownerCount == 0)
    }

    @Test func initializationFailureCarriesTheGLFWMessage() {
        let driver = FakeGLFWDriver()
        driver.initializeSucceeds = false
        let platform = GLFWPlatform(driver: driver)

        #expect(throws: GLFWPlatform.Error.initFailed("init failed")) {
            try platform.acquire()
        }
        #expect(platform.ownerCount == 0)
        #expect(platform.lastErrorMessage == "init failed")
    }

    @Test func initializesAgainAfterTheLastRelease() throws {
        let driver = FakeGLFWDriver()
        let platform = GLFWPlatform(driver: driver)

        try platform.acquire()
        platform.release()
        try platform.acquire()

        #expect(driver.initializeCalls == 2)
    }

    @Test func loaderFailureMapsToGLLoaderFailed() throws {
        let driver = FakeGLFWDriver()
        driver.loaderSucceeds = false
        let platform = GLFWPlatform(driver: driver)
        let window = try platform.createWindow(width: 8, height: 8, title: "t")

        #expect(throws: GLFWPlatform.Error.glLoaderFailed) {
            try platform.makeCurrent(window)
        }
    }

    @Test(.enabled(if: GLTestContext.isEnabled, "Needs a display. Set OPENSWIFTUI_RUN_GL_TESTS=1."))
    func realPlatformAcquireTwiceReleaseTwice() throws {
        let platform = GLFWPlatform.shared
        let before = platform.ownerCount

        try platform.acquire()
        try platform.acquire()
        #expect(platform.ownerCount == before + 2)
        platform.release()
        platform.release()
        #expect(platform.ownerCount == before)
    }

    // MARK: - Context hints (US-092)

    @Test func windowIsRequestedAsAThreeThreeCoreContext() throws {
        let driver = FakeGLFWDriver()
        let platform = GLFWPlatform(driver: driver)

        _ = try platform.createWindow(width: 8, height: 8, title: "t")

        let hints = try #require(driver.attempts.first)
        #expect(hints[Int(GLFW_CONTEXT_VERSION_MAJOR)] == 3)
        #expect(hints[Int(GLFW_CONTEXT_VERSION_MINOR)] == 3)
        #expect(hints[Int(GLFW_OPENGL_PROFILE)] == Int(GLFW_OPENGL_CORE_PROFILE))
        #expect(hints[Int(GLFW_OPENGL_FORWARD_COMPAT)] == Int(GLFW_TRUE))
        #expect(hints[Int(GLFW_STENCIL_BITS)] == 8)
        #expect(hints[Int(GLFW_SAMPLES)] == 4)
        #expect(hints[Int(GLFW_SRGB_CAPABLE)] == Int(GLFW_TRUE))
        #expect(driver.attempts.count == 1)
    }

    @Test func hiddenWindowsClearTheVisibleHint() throws {
        let driver = FakeGLFWDriver()
        let platform = GLFWPlatform(driver: driver)

        _ = try platform.createWindow(width: 8, height: 8, title: "t", visible: false)

        #expect(driver.attempts.first?[Int(GLFW_VISIBLE)] == Int(GLFW_FALSE))
    }

    @Test func failureWithMultisamplingRetriesOnceWithoutIt() throws {
        let driver = FakeGLFWDriver()
        driver.createsWindow = { $0[Int(GLFW_SAMPLES)] == 0 }
        let platform = GLFWPlatform(driver: driver)

        _ = try platform.createWindow(width: 8, height: 8, title: "t")

        #expect(driver.attempts.map { $0[Int(GLFW_SAMPLES)] } == [4, 0])
        #expect(driver.attempts.last?[Int(GLFW_CONTEXT_VERSION_MAJOR)] == 3)
    }

    @Test func failureOnBothAttemptsThrowsWithTheGLFWMessage() {
        let driver = FakeGLFWDriver()
        driver.createsWindow = { _ in false }
        let platform = GLFWPlatform(driver: driver)

        #expect(throws: GLFWPlatform.Error.windowCreationFailed("no such visual")) {
            try platform.createWindow(width: 8, height: 8, title: "t")
        }
        #expect(driver.attempts.count == 2)
    }
}
