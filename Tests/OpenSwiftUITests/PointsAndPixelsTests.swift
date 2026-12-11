//
// PointsAndPixelsTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

private struct DefaultSizedApp: App {
    var body: some Scene {
        Window("Main", id: "main") { Color.red.frame(width: 100, height: 100) }
            .defaultSize(width: 800, height: 600)
    }
}

@MainActor
@Suite("Points and pixels")
struct PointsAndPixelsTests {
    /// Opens the 800 x 600 point window on a monitor whose screen coordinates cover `perPoint` per point.
    private func open(perPoint: Double, scale: Double) throws -> (WindowManagerRig, AppGraph, _Window) {
        let rig = WindowManagerRig()
        rig.system.initialContentScale = scale
        rig.system.initialScreenCoordinatesPerPoint = perPoint
        rig.system.monitors = [DisplayInfo(id: 1, width: 4000, height: 3000, contentScale: scale, screenCoordinatesPerPoint: perPoint, isPrimary: true)]
        let graph = AppGraph(app: DefaultSizedApp())
        let window = try #require(rig.manager.launch(graph.outputs.entries.wrappedValue).first)
        return (rig, graph, window)
    }

    private func proposedSize(of window: _Window) throws -> Size3D {
        try #require((window.contentView as? any ViewRendererHost)?.viewGraph.proposedSize)
    }

    // MARK: H-1

    @Test func `an eight hundred by six hundred point window at scale one point five is asked in pixels on windows`() throws {
        let (rig, graph, window) = try open(perPoint: 1.5, scale: 1.5)
        defer { withExtendedLifetime(graph) {} }

        let request = try #require(rig.system.createRequests().first)
        #expect(request.width == 1200 && request.height == 900)
        // The graph is proposed the 800 x 600 points, not the 1200 x 900 screen coordinates: the content is not cut off.
        #expect(try proposedSize(of: window) == Size3D(width: 800, height: 600))
    }

    @Test func `on mac OS screen coordinates are already points`() throws {
        let (rig, graph, window) = try open(perPoint: 1, scale: 2)
        defer { withExtendedLifetime(graph) {} }

        let request = try #require(rig.system.createRequests().first)
        #expect(request.width == 800 && request.height == 600)
        #expect(try proposedSize(of: window) == Size3D(width: 800, height: 600))
    }

    @Test(arguments: [1.0, 1.5, 2.0])
    func `the graph always lays out in points on windows`(scale: Double) throws {
        let (rig, graph, window) = try open(perPoint: scale, scale: scale)
        defer { withExtendedLifetime(graph) {} }

        let request = try #require(rig.system.createRequests().first)
        #expect(request.width == Int((800 * scale).rounded()))
        #expect(try proposedSize(of: window) == Size3D(width: 800, height: 600))
        #expect(window.state.size == Size3D(width: 800, height: 600))
    }

    // MARK: Following the window

    @Test func `resizing keeps the proposal in points`() throws {
        let (rig, graph, window) = try open(perPoint: 2, scale: 2)
        defer { withExtendedLifetime(graph) {} }

        rig.system.fire(.resized(width: 1000, height: 800), for: window.handle)
        #expect(try proposedSize(of: window) == Size3D(width: 500, height: 400))
    }

    @Test func `moving to another scale changes the point size not the screen size`() throws {
        let (rig, graph, window) = try open(perPoint: 1, scale: 1)
        defer { withExtendedLifetime(graph) {} }

        rig.system.setScreenCoordinatesPerPoint(2, of: window.handle)
        rig.system.fire(.contentScaleChanged(2), for: window.handle)

        #expect(window.state.screenCoordinatesPerPoint == 2)
        #expect(try proposedSize(of: window) == Size3D(width: 400, height: 300))
    }

    // MARK: The rule

    @Test func `the factor is the scale where screen coordinates are pixels and one elsewhere`() {
        #expect(WindowScale.screenCoordinatesPerPoint(contentScale: 1.5, screenCoordinatesArePixels: true) == 1.5)
        #expect(WindowScale.screenCoordinatesPerPoint(contentScale: 1.5, screenCoordinatesArePixels: false) == 1)
        #expect(WindowScale.screenCoordinatesPerPoint(contentScale: 0, screenCoordinatesArePixels: true) == 1)
    }

    @Test func `the display proxy is in points`() {
        let proxy = DisplayProxy(DisplayInfo(id: 1, width: 3000, height: 1500, screenCoordinatesPerPoint: 1.5))
        #expect(proxy.bounds.size == Size3D(width: 2000, height: 1000))
    }
}
