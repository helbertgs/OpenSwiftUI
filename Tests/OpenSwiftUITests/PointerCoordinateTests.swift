//
// PointerCoordinateTests.swift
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
@Suite("Pointer coordinates")
struct PointerCoordinateTests {
    private func open(perPoint: Double) throws -> (WindowManagerRig, AppGraph, _Window) {
        let rig = WindowManagerRig()
        rig.system.initialContentScale = perPoint
        rig.system.initialScreenCoordinatesPerPoint = perPoint
        rig.system.monitors = [DisplayInfo(id: 1, width: 4000, height: 3000, contentScale: perPoint, screenCoordinatesPerPoint: perPoint, isPrimary: true)]
        let graph = AppGraph(app: OneWindow())
        let window = try #require(rig.manager.launch(graph.outputs.entries.wrappedValue).first)
        return (rig, graph, window)
    }

    @Test(arguments: [1.0, 1.5, 2.0])
    func `the cursor arrives in points at every scale`(scale: Double) throws {
        let (rig, graph, window) = try open(perPoint: scale)
        defer { withExtendedLifetime(graph) {} }

        // The window system reports screen coordinates: 300 points are 300 x scale of them.
        rig.system.fire(.pointerMoved(location: Point3D(x: 300 * scale, y: 150 * scale), time: 1, modifiers: []), for: window.handle)
        rig.system.fire(.pointerButton(button: 0, phase: .pressed, location: Point3D(x: 300 * scale, y: 150 * scale), time: 2, modifiers: []), for: window.handle)
        rig.system.fire(.scroll(deltaX: 0, deltaY: 1, location: Point3D(x: 300 * scale, y: 150 * scale), time: 3, modifiers: []), for: window.handle)

        let events = window.takeInput()
        #expect(events == [
            .pointerMoved(location: Point3D(x: 300, y: 150), time: 1, modifiers: []),
            .pointerButton(button: 0, phase: .pressed, location: Point3D(x: 300, y: 150), time: 2, modifiers: []),
            .scroll(deltaX: 0, deltaY: 1, location: Point3D(x: 300, y: 150), time: 3, modifiers: []),
        ])
    }

    @Test func `a window moved to another scale converts with the new factor`() throws {
        let (rig, graph, window) = try open(perPoint: 1)
        defer { withExtendedLifetime(graph) {} }
        rig.system.setScreenCoordinatesPerPoint(2, of: window.handle)
        rig.system.fire(.contentScaleChanged(2), for: window.handle)

        rig.system.fire(.pointerEntered(true, location: Point3D(x: 100, y: 40), time: 1), for: window.handle)
        #expect(window.takeInput() == [.pointerEntered(true, location: Point3D(x: 50, y: 20), time: 1)])
    }

    @Test func `keys and text have no location and are not changed`() throws {
        let (rig, graph, window) = try open(perPoint: 2)
        defer { withExtendedLifetime(graph) {} }
        let key = InputEvent.key(code: 1, scanCode: 2, phase: .pressed, isRepeat: true, time: 1, modifiers: .command)
        rig.system.fire(key, for: window.handle)
        #expect(window.takeInput() == [key])
    }
}
