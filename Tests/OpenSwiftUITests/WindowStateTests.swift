//
// WindowStateTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("WindowState")
struct WindowStateTests {
    @Test func `every event writes its field`() {
        var state = WindowState()
        state.apply(.moved(x: 10, y: 20))
        state.apply(.resized(width: 640, height: 480))
        state.apply(.framebufferResized(width: 1280, height: 960))
        state.apply(.contentScaleChanged(2))
        state.apply(.focusChanged(true))
        state.apply(.miniaturizedChanged(true))
        state.apply(.maximizedChanged(true))
        state.apply(.closeRequested)

        #expect(state.position == Point3D(x: 10, y: 20))
        #expect(state.size == Size3D(width: 640, height: 480))
        #expect(state.framebufferSize == (1280, 960))
        #expect(state.displayScale == 2)
        #expect(state.isFocused && state.isMiniaturized && state.isMaximized && state.closeRequested)
    }

    @Test func `repeating A value changes nothing`() {
        var state = WindowState()
        let first = state.apply(.focusChanged(true))
        let again = state.apply(.focusChanged(true))
        let refresh = state.apply(.refreshRequested)
        #expect(first && !again && !refresh)
    }

    @Test func `size is in points when screen coordinates are more than points`() {
        var state = WindowState()
        state.screenCoordinatesPerPoint = 2
        state.apply(.resized(width: 800, height: 600))
        #expect(state.size == Size3D(width: 400, height: 300))
    }

    @Test func `starts from the geometry the system reports`() {
        let state = WindowState(WindowGeometry(x: 5, y: 6, width: 300, height: 200, framebufferWidth: 600, framebufferHeight: 400, contentScale: 2, isMaximized: true, isFocused: true))
        #expect(state.size == Size3D(width: 300, height: 200))
        #expect(state.framebufferSize == (600, 400))
        #expect(state.displayScale == 2 && state.isMaximized && state.isFocused)
    }
}

@MainActor
@Suite("WindowState in a window")
struct WindowStateWindowTests {
    private func window() throws -> (WindowManagerRig, _Window) {
        let rig = WindowManagerRig()
        let window = try _Window(frame: Rect3D(origin: .zero, size: Size3D(width: 100, height: 100)), platform: rig.platform)
        return (rig, window)
    }

    @Test func `four callbacks in one wake up are one dirty state`() throws {
        let (rig, window) = try window()
        _ = window.takeState()
        #expect(!window.isDirty)

        rig.system.fire(.resized(width: 300, height: 200), for: window.handle)
        rig.system.fire(.framebufferResized(width: 300, height: 200), for: window.handle)
        rig.system.fire(.contentScaleChanged(1.5), for: window.handle)
        rig.system.fire(.moved(x: 4, y: 5), for: window.handle)

        #expect(window.isDirty)
        let state = window.takeState()
        #expect(state.size == Size3D(width: 300, height: 200) && state.displayScale == 1.5 && state.position == Point3D(x: 4, y: 5))
        #expect(!window.isDirty)
    }

    @Test func `focus maximize miniaturize and close write the state`() throws {
        let (rig, window) = try window()
        rig.system.fire(.focusChanged(true), for: window.handle)
        rig.system.fire(.maximizedChanged(true), for: window.handle)
        rig.system.fire(.miniaturizedChanged(true), for: window.handle)
        rig.system.fire(.closeRequested, for: window.handle)
        #expect(window.state.isFocused && window.state.isMaximized && window.state.closeRequested)
        #expect(window.isMiniaturized)
    }
}
