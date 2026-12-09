//
// WindowScaleTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
@testable import OpenSwiftUI

@MainActor
@Suite("WindowScale")
struct WindowScaleTests {

    @Test(arguments: [1.0, 1.25, 1.5, 2.0, 3.0])
    func contentScaleWinsWhenGLFWReportsIt(scale: Double) {
        #expect(WindowScale.displayScale(contentScaleX: scale, framebufferWidth: 999, windowWidth: 3) == scale)
    }

    @Test func fallsBackToFramebufferOverWindowWidth() {
        #expect(WindowScale.displayScale(contentScaleX: nil, framebufferWidth: 1200, windowWidth: 800) == 1.5)
        #expect(WindowScale.displayScale(contentScaleX: 0, framebufferWidth: 1600, windowWidth: 800) == 2)
        #expect(WindowScale.displayScale(contentScaleX: .nan, framebufferWidth: 800, windowWidth: 800) == 1)
        #expect(WindowScale.displayScale(contentScaleX: -1, framebufferWidth: 1000, windowWidth: 800) == 1.25)
    }

    @Test func fallsBackToOneWhenNothingIsKnown() {
        #expect(WindowScale.displayScale(contentScaleX: nil, framebufferWidth: 0, windowWidth: 0) == 1)
        #expect(WindowScale.displayScale(contentScaleX: nil, framebufferWidth: 100, windowWidth: 0) == 1)
        #expect(WindowScale.displayScale(contentScaleX: .infinity, framebufferWidth: 0, windowWidth: 10) == 1)
    }

    @Test func aMonitorScaleIsItsXValue() {
        // `Screen.displayScale` is `WindowScale` applied to `Screen.contentScale.width`.
        #expect(WindowScale.displayScale(contentScaleX: 1.5, framebufferWidth: 0, windowWidth: 0) == 1.5)
    }

    // MARK: Callbacks

    @MainActor
    final class Target : FramebufferResizeTarget {
        var framebufferPixelSize = (width: 0, height: 0)
        var displayScale = 1.0
        var events: [String] = []
        func resizeColorTarget() { events.append("resize \(framebufferPixelSize.width)x\(framebufferPixelSize.height)") }
        func invalidate() { events.append("invalidate") }
    }

    @Test func aFramebufferResizeUpdatesTheTargetThenInvalidates() {
        let target = Target()
        GLFWFramebufferResize.framebufferSizeChanged(width: 1200, height: 900, on: target)
        #expect(target.events == ["resize 1200x900", "invalidate"])
    }

    @Test func aContentScaleChangeUpdatesDisplayScaleThenInvalidates() {
        let target = Target()
        target.framebufferPixelSize = (1200, 900)
        GLFWFramebufferResize.contentScaleChanged(x: 1.5, windowWidth: 800, on: target)
        #expect(target.displayScale == 1.5)
        #expect(target.events == ["invalidate"])
    }
}
