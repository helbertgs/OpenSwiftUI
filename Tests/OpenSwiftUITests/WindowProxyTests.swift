//
// WindowProxyTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

private struct TwoWindows: App {
    var body: some Scene {
        Window("A", id: "a") { Color.red.frame(width: 200, height: 100) }
        Window("B", id: "b") { Color.blue.frame(width: 120, height: 80) }
            .defaultWindowPlacement { content, context in
                let size = content.sizeThatFits(.unspecified)
                let area = context.defaultDisplay.visibleRect
                return WindowPlacement(Point3D(x: area.origin.x + 10, y: area.origin.y + 20), size: size)
            }
    }
}

@MainActor
@Suite("WindowProxy and WindowPlacementContext")
struct WindowProxyTests {
    @Test func `the proxy carries the identifier and the phase`() {
        let proxy = WindowProxy(id: "main", phase: .active)
        #expect(proxy.id == "main" && proxy.phase == .active)
        #expect(proxy != WindowProxy(id: "main", phase: .inactive))
    }

    @Test func `the context lists the open windows and the default display`() throws {
        let rig = WindowManagerRig()
        rig.system.monitors = [DisplayInfo(id: 1, width: 1000, height: 700, workAreaWidth: 1000, workAreaHeight: 660, isPrimary: true)]
        let graph = AppGraph(app: TwoWindows())
        let list = graph.outputs.entries.wrappedValue
        let first = try #require(withExtendedLifetime(graph) { rig.manager.open(list[0]) })

        let context = try rig.manager.placementContext(display: #require(rig.manager.defaultDisplay()))
        #expect(context.windows.map(\.id) == ["a"])
        #expect(context.defaultDisplay.visibleRect.size == Size3D(width: 1000, height: 660))
        _ = first
    }

    @Test func `default window placement decides size and position`() throws {
        let rig = WindowManagerRig()
        rig.system.monitors = [DisplayInfo(id: 1, x: 0, y: 0, width: 1000, height: 700, workAreaX: 5, workAreaY: 7, workAreaWidth: 1000, workAreaHeight: 660, isPrimary: true)]
        let graph = AppGraph(app: TwoWindows())
        let list = graph.outputs.entries.wrappedValue

        let window = try #require(withExtendedLifetime(graph) { rig.manager.open(list[1]) })

        let geometry = rig.system.geometry(of: window.handle)
        #expect(geometry.x == 15 && geometry.y == 27)
        #expect(geometry.width == 120 && geometry.height == 80)
    }
}
