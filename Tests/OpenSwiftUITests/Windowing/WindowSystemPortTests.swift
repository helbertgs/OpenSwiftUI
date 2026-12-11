//
// WindowSystemPortTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
struct WindowSystemPortTests {
    private func makeWindow(_ system: FakeWindowSystem, _ request: WindowRequest = WindowRequest(title: "t", width: 400, height: 300)) -> WindowHandle {
        system.createWindow(request)!
    }

    @Test func `handles are distinct and hashable`() {
        let system = FakeWindowSystem()
        let a = makeWindow(system)
        let b = makeWindow(system)

        #expect(a != b)
        #expect(Set([a, b, a]).count == 2)
    }

    @Test func `create window records the request and keeps its geometry`() {
        let system = FakeWindowSystem()
        let request = WindowRequest(title: "Hello", width: 640, height: 480, x: 10, y: 20, isVisible: true, isResizable: false)

        let window = makeWindow(system, request)

        #expect(system.createRequests() == [request])
        #expect(system.titles[window] == "Hello")
        let geometry = system.geometry(of: window)
        #expect(geometry.x == 10 && geometry.y == 20)
        #expect(geometry.width == 640 && geometry.height == 480)
        #expect(geometry.isVisible)
        #expect(!geometry.isResizable)
    }

    @Test func `framebuffer follows the content scale`() {
        let system = FakeWindowSystem()
        system.initialContentScale = 1.5

        let window = makeWindow(system, WindowRequest(width: 800, height: 600))

        let geometry = system.geometry(of: window)
        #expect(geometry.contentScale == 1.5)
        #expect(geometry.framebufferWidth == 1200)
        #expect(geometry.framebufferHeight == 900)
    }

    @Test func `mutators are recorded and applied`() {
        let system = FakeWindowSystem()
        let window = makeWindow(system)

        system.setTitle("New", of: window)
        system.setPosition(5, 6, of: window)
        system.setSize(200, 100, of: window)
        system.setAttribute(.floating, true, of: window)
        system.setCursor(.pointingHand, of: window)

        #expect(system.titles[window] == "New")
        #expect(system.geometry(of: window).x == 5)
        #expect(system.geometry(of: window).width == 200)
        #expect(system.geometry(of: window).isFloating)
        #expect(system.cursors[window] == .pointingHand)
        #expect(system.calls.suffix(5) == [
            .setTitle("New", window),
            .setPosition(5, 6, window),
            .setSize(200, 100, window),
            .setAttribute(.floating, true, window),
            .setCursor(.pointingHand, window),
        ])
    }

    @Test func `destroy window forgets it`() {
        let system = FakeWindowSystem()
        let window = makeWindow(system)

        system.destroyWindow(window)

        #expect(system.windows[window] == nil)
        #expect(system.calls.last == .destroyWindow(window))
    }

    @Test func `failure is reported`() {
        let system = FakeWindowSystem()
        system.createSucceeds = false
        system.initializeSucceeds = false

        #expect(!system.initialize())
        #expect(system.createWindow(WindowRequest()) == nil)
        #expect(system.lastErrorMessage == "create failed")
    }

    @Test func `displays are reported`() {
        let system = FakeWindowSystem()
        system.monitors = [
            DisplayInfo(id: 1, width: 1920, height: 1080, isPrimary: true),
            DisplayInfo(id: 2, x: 1920, width: 2560, height: 1440, contentScale: 1.5),
        ]

        #expect(system.displays().map(\.id) == [1, 2])
        #expect(system.displays()[1].workAreaWidth == 2560, "the work area defaults to the whole monitor")
    }

    @Test func `state events reach the sink and update the window`() {
        let system = FakeWindowSystem()
        let sink = RecordingWindowSink()
        let window = makeWindow(system)
        system.setEventSink(sink, for: window)

        system.fire(.resized(width: 500, height: 400), for: window)
        system.fire(.focusChanged(true), for: window)

        #expect(sink.stateEvents.map(\.1) == [.resized(width: 500, height: 400), .focusChanged(true)])
        #expect(system.geometry(of: window).width == 500)
        #expect(system.geometry(of: window).isFocused)
    }

    @Test func `input events use their own channel and keep their order`() {
        let system = FakeWindowSystem()
        let sink = RecordingWindowSink()
        let window = makeWindow(system)
        system.setEventSink(sink, for: window)
        let origin = Point3D.zero

        system.fire(.pointerButton(button: 0, phase: .pressed, location: origin, time: 1, modifiers: []), for: window)
        system.fire(.text("a", time: 1.1), for: window)
        system.fire(.pointerButton(button: 0, phase: .released, location: origin, time: 1.2, modifiers: []), for: window)

        #expect(sink.stateEvents.isEmpty)
        #expect(sink.inputEvents.count == 3)
        guard case .pointerButton(_, .pressed, _, _, _) = sink.inputEvents[0].1,
              case .text("a", _) = sink.inputEvents[1].1,
              case .pointerButton(_, .released, _, _, _) = sink.inputEvents[2].1
        else {
            Issue.record("input events arrived out of order")
            return
        }
    }

    @Test func `removing the sink stops the delivery`() {
        let system = FakeWindowSystem()
        let sink = RecordingWindowSink()
        let window = makeWindow(system)
        system.setEventSink(sink, for: window)
        system.setEventSink(nil, for: window)

        system.fire(.closeRequested, for: window)

        #expect(sink.stateEvents.isEmpty)
        #expect(!system.hasSink(for: window))
    }

    @Test func `wait events records the timeout and runs the hook`() {
        let system = FakeWindowSystem()
        var seen: [Double?] = []
        system.onWaitEvents = { seen.append($0) }

        system.waitEvents(timeout: 0.016)
        system.waitEvents(timeout: nil)

        #expect(seen == [0.016, nil])
        #expect(system.calls == [.waitEvents(0.016), .waitEvents(nil)])
    }

    @Test func `post empty event can be called from another thread`() async {
        let system = FakeWindowSystem()

        await withTaskGroup(of: Void.self) { group in
            for _ in 0 ..< 10 { group.addTask { system.postEmptyEvent() } }
        }

        #expect(system.postedEmptyEvents == 10)
    }

    @Test func `request defaults match the current windows`() {
        let request = WindowRequest()
        #expect(request.width == 800 && request.height == 600)
        #expect(!request.isVisible, "windows are created hidden, configured, then shown")
        #expect(request.samples == 4 && request.stencilBits == 8 && request.sRGB)
    }
}
