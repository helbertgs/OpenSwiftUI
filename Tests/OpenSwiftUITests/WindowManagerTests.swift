//
// WindowManagerTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

private struct OneWindowApp: App {
    var level: WindowLevel = .normal
    var title = "Main"

    var body: some Scene {
        Window(title, id: "main") { Color.red.frame(width: 200, height: 100) }
            .windowLevel(level)
    }
}

@MainActor
@Suite("WindowManager")
struct WindowManagerTests {
    private func entries(of app: some App) -> (AppGraph, [SceneEntry]) {
        let graph = AppGraph(app: app)
        return (graph, graph.outputs.entries.wrappedValue)
    }

    // MARK: Creation

    @Test func `creates the window hidden configures it and shows it last`() throws {
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: OneWindowApp())

        let window = try #require(withExtendedLifetime(graph) { rig.manager.launch(list) }.first)

        let request = try #require(rig.system.createRequests().first)
        #expect(!request.isVisible)
        #expect(request.title == "Main")
        #expect(request.width == 200 && request.height == 100)
        // The sink is installed before the window is shown, and showing is the last thing that happens.
        let sink = try #require(rig.system.calls.firstIndex(of: .setEventSink(window.handle, installed: true)))
        let show = try #require(rig.system.calls.lastIndex(of: .setAttribute(.visible, true, window.handle)))
        #expect(sink < show)
        #expect(show == rig.system.calls.index(before: rig.system.calls.endIndex))
    }

    @Test func `the window opens centered on the usable area of the monitor`() throws {
        let rig = WindowManagerRig()
        rig.system.monitors = [DisplayInfo(id: 1, x: 0, y: 0, width: 1920, height: 1080, workAreaX: 0, workAreaY: 0, workAreaWidth: 1920, workAreaHeight: 1040, isPrimary: true)]
        let (graph, list) = entries(of: OneWindowApp())

        let window = try #require(withExtendedLifetime(graph) { rig.manager.launch(list) }.first)

        let geometry = rig.system.geometry(of: window.handle)
        #expect(geometry.x == (1920 - 200) / 2)
        #expect(geometry.y == (1040 - 100) / 2)
    }

    @Test func `default position aligns the corner of the window to the corner of the area`() throws {
        struct App1: App {
            var body: some Scene {
                Window("P", id: "p") { Color.red.frame(width: 200, height: 100) }.defaultPosition(.bottomTrailing)
            }
        }
        let rig = WindowManagerRig()
        rig.system.monitors = [DisplayInfo(id: 1, x: 100, y: 50, width: 1000, height: 800, isPrimary: true)]
        let (graph, list) = entries(of: App1())

        let window = try #require(withExtendedLifetime(graph) { rig.manager.launch(list) }.first)

        let geometry = rig.system.geometry(of: window.handle)
        #expect(geometry.x == 100 + 1000 - 200)
        #expect(geometry.y == 50 + 800 - 100)
    }

    @Test func `the window is asked floating and undecorated when its scene says so`() throws {
        struct App1: App {
            var body: some Scene {
                Window("F", id: "f") { Color.red.frame(width: 50, height: 50) }
                    .windowLevel(.floating)
                    .windowStyle(.hiddenTitleBar)
                    .windowResizability(.contentSize)
            }
        }
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: App1())

        _ = withExtendedLifetime(graph) { rig.manager.launch(list) }

        let request = try #require(rig.system.createRequests().first)
        #expect(request.isFloating)
        #expect(!request.isDecorated)
        #expect(!request.isResizable)
    }

    @Test func `the window asks for the surface the renderer needs`() throws {
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: OneWindowApp())

        _ = withExtendedLifetime(graph) { rig.manager.launch(list) }

        let request = try #require(rig.system.createRequests().first)
        #expect(request.samples == Rendering.OpenGL.Renderer.requirements.samples)
        #expect(request.stencilBits == Rendering.OpenGL.Renderer.requirements.stencilBits)
        #expect(request.sRGB == Rendering.OpenGL.Renderer.requirements.sRGB)
    }

    @Test func `a suppressed scene does not open at launch`() {
        struct App1: App {
            var body: some Scene {
                Window("A", id: "a") { Text("A") }
                Window("B", id: "b") { Text("B") }.defaultLaunchBehavior(.suppressed)
            }
        }
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: App1())

        let windows = withExtendedLifetime(graph) { rig.manager.launch(list) }

        #expect(windows.count == 1)
        #expect(rig.system.createRequests().first?.title == "A")
    }

    @Test func `each window has its own context and nothing is shared`() {
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: OneWindowApp())

        _ = withExtendedLifetime(graph) { rig.manager.launch(list); rig.manager.open(list[0]) }

        #expect(rig.system.createRequests().count == 2)
        #expect(rig.system.windows.count == 2)
    }

    // MARK: Monitor

    @Test func `the default monitor is the primary one when nothing has focus`() {
        let rig = WindowManagerRig()
        rig.system.monitors = [
            DisplayInfo(id: 1, x: 0, y: 0, width: 800, height: 600),
            DisplayInfo(id: 2, x: 800, y: 0, width: 800, height: 600, isPrimary: true),
        ]

        #expect(rig.manager.defaultDisplay()?.id == 2)
    }

    @Test func `the default monitor holds the focused window`() throws {
        let rig = WindowManagerRig()
        rig.system.monitors = [
            DisplayInfo(id: 1, x: 0, y: 0, width: 800, height: 600, isPrimary: true),
            DisplayInfo(id: 2, x: 800, y: 0, width: 800, height: 600),
        ]
        let (graph, list) = entries(of: OneWindowApp())
        let window = try #require(withExtendedLifetime(graph) { rig.manager.launch(list) }.first)
        rig.system.setAttribute(.focused, true, of: window.handle)
        rig.system.setPosition(900, 100, of: window.handle)

        #expect(rig.manager.defaultDisplay()?.id == 2)
    }

    @Test func `without monitors the window system chooses the position`() throws {
        let rig = WindowManagerRig()
        rig.system.monitors = []
        let (graph, list) = entries(of: OneWindowApp())

        _ = withExtendedLifetime(graph) { rig.manager.launch(list) }

        let request = try #require(rig.system.createRequests().first)
        #expect(request.x == nil && request.y == nil)
    }

    // MARK: Cascade

    @Test func `the next window of the same scene is moved down`() throws {
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: OneWindowApp())
        let (first, second) = withExtendedLifetime(graph) { (rig.manager.open(list[0]), rig.manager.open(list[0])) }

        let a = try rig.system.geometry(of: #require(first).handle)
        let b = try rig.system.geometry(of: #require(second).handle)
        #expect(b.x == a.x + WindowManager.cascadeOffset)
        #expect(b.y == a.y + WindowManager.cascadeOffset)
    }

    // MARK: Reconciling

    @Test func `reconciling sends only what differed`() throws {
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: OneWindowApp())
        let window = try #require(withExtendedLifetime(graph) { rig.manager.launch(list) }.first)
        let before = rig.system.calls.count

        let (graph2, list2) = entries(of: OneWindowApp(level: .floating))
        withExtendedLifetime(graph2) { rig.manager.reconcile(list2) }

        #expect(Array(rig.calls(after: before)) == [.setAttribute(.floating, true, window.handle)])
    }

    @Test func `reconciling the same configuration sends nothing`() {
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: OneWindowApp())
        _ = withExtendedLifetime(graph) { rig.manager.launch(list) }
        let before = rig.system.calls.count

        withExtendedLifetime(graph) { rig.manager.reconcile(list) }

        #expect(rig.calls(after: before).isEmpty)
    }

    @Test func `a new title is sent alone`() throws {
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: OneWindowApp())
        let window = try #require(withExtendedLifetime(graph) { rig.manager.launch(list) }.first)
        let before = rig.system.calls.count

        let (graph2, list2) = entries(of: OneWindowApp(title: "Renamed"))
        withExtendedLifetime(graph2) { rig.manager.reconcile(list2) }

        #expect(Array(rig.calls(after: before)) == [.setTitle("Renamed", window.handle)])
    }

    @Test func `a scene that is gone closes its window`() throws {
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: OneWindowApp())
        let window = try #require(withExtendedLifetime(graph) { rig.manager.launch(list) }.first)

        rig.manager.reconcile([])
        window.update()

        #expect(!window.isOpen)
        #expect(rig.manager.instances.isEmpty)
    }

    @Test func `close by ID closes the windows of the entry`() throws {
        let rig = WindowManagerRig()
        let (graph, list) = entries(of: OneWindowApp())
        let window = try #require(withExtendedLifetime(graph) { rig.manager.launch(list) }.first)

        rig.manager.close(id: "main")
        window.update()

        #expect(!window.isOpen)
    }

    // MARK: Ending

    @Test func `closing the last window ends the loop and the window system`() {
        let rig = WindowManagerRig()
        rig.closeEveryWindowWhenTheLoopWaits()
        let (graph, list) = entries(of: OneWindowApp())
        _ = withExtendedLifetime(graph) { rig.manager.launch(list) }

        rig.loop.run()

        #expect(rig.loop.windows.isEmpty)
        #expect(rig.system.calls.contains(.terminate))
        #expect(rig.platform.ownerCount == 0)
    }
}
