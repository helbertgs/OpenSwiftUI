//
// InputQueueOrderTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

private struct OneWindow: App {
    var body: some Scene {
        Window("Main", id: "main") { Color.red.frame(width: 200, height: 100) }
    }
}

@MainActor
@Suite("Input queue")
struct InputQueueOrderTests {
    private func open() throws -> (WindowManagerRig, AppGraph, _Window) {
        let rig = WindowManagerRig()
        let graph = AppGraph(app: OneWindow())
        let window = try #require(rig.manager.launch(graph.outputs.entries.wrappedValue).first)
        return (rig, graph, window)
    }

    private func at(_ x: Double) -> Point3D { Point3D(x: x, y: 0) }

    @Test func `no click or key is lost and the order is kept`() throws {
        let (rig, graph, window) = try open()
        defer { withExtendedLifetime(graph) {} }
        let events: [InputEvent] = [
            .pointerButton(button: 0, phase: .pressed, location: at(1), time: 1, modifiers: []),
            .pointerButton(button: 0, phase: .released, location: at(1), time: 2, modifiers: []),
            .key(code: 65, scanCode: 30, phase: .pressed, isRepeat: false, time: 3, modifiers: .shift),
            .text("A", time: 3),
            .key(code: 65, scanCode: 30, phase: .released, isRepeat: false, time: 4, modifiers: []),
            .scroll(deltaX: 0, deltaY: -1, location: at(1), time: 5, modifiers: []),
            .drop(paths: ["a.txt"], location: at(1), time: 6),
        ]
        for event in events { rig.system.fire(event, for: window.handle) }
        #expect(window.takeInput() == events)
        #expect(window.takeInput().isEmpty)
    }

    @Test func `only the cursor movement is coalesced and the last one wins`() throws {
        let (rig, graph, window) = try open()
        defer { withExtendedLifetime(graph) {} }
        let click = InputEvent.pointerButton(button: 0, phase: .pressed, location: at(3), time: 2, modifiers: [])
        rig.system.fire(.pointerMoved(location: at(1), time: 1, modifiers: []), for: window.handle)
        rig.system.fire(.pointerMoved(location: at(2), time: 1.5, modifiers: []), for: window.handle)
        rig.system.fire(.pointerMoved(location: at(3), time: 1.9, modifiers: []), for: window.handle)
        rig.system.fire(click, for: window.handle)
        rig.system.fire(.pointerMoved(location: at(4), time: 3, modifiers: []), for: window.handle)

        // The movement after the click is kept apart: the click stays between the two positions.
        #expect(window.takeInput() == [.pointerMoved(location: at(3), time: 1.9, modifiers: []), click, .pointerMoved(location: at(4), time: 3, modifiers: [])])
    }

    @Test func `the wake up delivers the input to the graph before the state is committed`() throws {
        let (rig, graph, window) = try open()
        defer { withExtendedLifetime(graph) {} }
        let host = try #require(window.contentView as? any ViewRendererHost)
        let before = rig.manager.commitCount
        rig.system.fire(.focusChanged(true), for: window.handle)
        rig.system.fire(.text("x", time: 1), for: window.handle)

        var inputWhenCommitted: Int?
        let wake = try #require(rig.loop.onWakeUp)
        wake()
        inputWhenCommitted = host.viewGraph.receivedInput.count

        #expect(inputWhenCommitted == 1)
        #expect(host.viewGraph.receivedInput == [.text("x", time: 1)])
        #expect(rig.manager.commitCount == before + 1)
        #expect(window.takeInput().isEmpty)
    }

    @Test func `glfw modifier bits map to event modifiers`() {
        #expect(Windowing.GLFW.System.modifiers(glfwMods: 0) == [])
        #expect(Windowing.GLFW.System.modifiers(glfwMods: 1) == .shift)
        #expect(Windowing.GLFW.System.modifiers(glfwMods: 2) == .control)
        #expect(Windowing.GLFW.System.modifiers(glfwMods: 4) == .option)
        #expect(Windowing.GLFW.System.modifiers(glfwMods: 8) == .command)
        #expect(Windowing.GLFW.System.modifiers(glfwMods: 3) == [.shift, .control])
    }
}
