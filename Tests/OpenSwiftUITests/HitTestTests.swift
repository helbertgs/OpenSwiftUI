//
// HitTestTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Counts what the handlers of a test do.
@MainActor
final class Recorder {
    var taps: [String] = []
    var hovers: [String] = []
}

private struct OneWindow: App {
    @MainActor static let recorder = Recorder()
    var body: some Scene {
        Window("Main", id: "main") {
            Color.red.frame(width: 200, height: 100).onTapGesture { Self.recorder.taps.append("tap") }
        }
        .defaultSize(width: 800, height: 600)
    }
}

@MainActor
@Suite("Hit testing")
struct HitTestTests {
    private let window = Size3D(width: 800, height: 600)

    private func graph(_ view: some View) -> ViewGraph {
        ViewGraph(rootView: view, size: window)
    }

    private func click(_ graph: ViewGraph, at point: Point3D, time: Double = 0) {
        graph.send(.pointerButton(button: 0, phase: .pressed, location: point, time: time, modifiers: []))
        graph.send(.pointerButton(button: 0, phase: .released, location: point, time: time, modifiers: []))
    }

    // The 200 x 100 box is centered in 800 x 600: x 300...500, y 250...350.
    private let inside = Point3D(x: 400, y: 300)
    private let outside = Point3D(x: 100, y: 100)

    @Test func `a tap inside the frame fires`() {
        let recorder = Recorder()
        let graph = graph(Color.red.frame(width: 200, height: 100).onTapGesture { recorder.taps.append("a") })
        click(graph, at: inside)
        click(graph, at: outside)
        #expect(recorder.taps == ["a"])
    }

    @Test func `a tap that leaves the target before the button comes up does not fire`() {
        let recorder = Recorder()
        let graph = graph(Color.red.frame(width: 200, height: 100).onTapGesture { recorder.taps.append("a") })
        graph.send(.pointerButton(button: 0, phase: .pressed, location: inside, time: 0, modifiers: []))
        graph.send(.pointerButton(button: 0, phase: .released, location: outside, time: 0, modifiers: []))
        #expect(recorder.taps.isEmpty)
    }

    @Test func `a double tap fires the count two handler only on the second tap`() {
        let recorder = Recorder()
        let graph = graph(Color.red.frame(width: 200, height: 100).onTapGesture(count: 2) { recorder.taps.append("double") })
        click(graph, at: inside, time: 1.0)
        #expect(recorder.taps.isEmpty)
        click(graph, at: inside, time: 1.2)
        #expect(recorder.taps == ["double"])
    }

    @Test func `two taps too far apart are not A double tap`() {
        let recorder = Recorder()
        let graph = graph(Color.red.frame(width: 200, height: 100).onTapGesture(count: 2) { recorder.taps.append("double") })
        click(graph, at: inside, time: 1.0)
        click(graph, at: inside, time: 2.0)
        #expect(recorder.taps.isEmpty)
    }

    @Test func `hover enters and leaves`() {
        let recorder = Recorder()
        let graph = graph(Color.red.frame(width: 200, height: 100).onHover { recorder.hovers.append($0 ? "in" : "out") })
        graph.send(.pointerMoved(location: outside, time: 0, modifiers: []))
        graph.send(.pointerMoved(location: inside, time: 0, modifiers: []))
        graph.send(.pointerMoved(location: Point3D(x: 410, y: 300), time: 0, modifiers: []))
        graph.send(.pointerMoved(location: outside, time: 0, modifiers: []))
        #expect(recorder.hovers == ["in", "out"])
    }

    @Test func `the cursor leaving the window ends the hover`() {
        let recorder = Recorder()
        let graph = graph(Color.red.frame(width: 200, height: 100).onHover { recorder.hovers.append($0 ? "in" : "out") })
        graph.send(.pointerMoved(location: inside, time: 0, modifiers: []))
        graph.send(.pointerEntered(false, location: inside, time: 0))
        #expect(recorder.hovers == ["in", "out"])
    }

    @Test func `allows hit testing false hides the content`() {
        let recorder = Recorder()
        let graph = graph(Color.red.frame(width: 200, height: 100).onTapGesture { recorder.taps.append("a") }.allowsHitTesting(false))
        click(graph, at: inside)
        #expect(recorder.taps.isEmpty)
    }

    @Test func `content shape sets the region of the tap`() {
        let recorder = Recorder()
        let graph = graph(Color.red.frame(width: 200, height: 100).contentShape(Circle()).onTapGesture { recorder.taps.append("a") })
        click(graph, at: Point3D(x: 302, y: 252)) // a corner of the frame, outside the circle
        #expect(recorder.taps.isEmpty)
        click(graph, at: inside)
        #expect(recorder.taps == ["a"])
    }

    @Test func `of two overlapping siblings only the one on top is hit`() {
        let recorder = Recorder()
        let graph = graph(ZStack {
            Color.red.frame(width: 200, height: 100).onTapGesture { recorder.taps.append("bottom") }
            Color.blue.frame(width: 200, height: 100).onTapGesture { recorder.taps.append("top") }
        })
        click(graph, at: inside)
        #expect(recorder.taps == ["top"])
    }

    @Test func `a target follows its offset`() {
        let recorder = Recorder()
        let graph = graph(Color.red.frame(width: 200, height: 100).onTapGesture { recorder.taps.append("a") }.offset(x: 150, y: 0))
        click(graph, at: Point3D(x: 320, y: 300)) // inside the original frame, outside the moved one? x 450...650
        #expect(recorder.taps.isEmpty)
        click(graph, at: Point3D(x: 600, y: 300))
        #expect(recorder.taps == ["a"])
    }

    @Test func `the tree has the frame and one identity per target`() {
        let graph = graph(Color.red.frame(width: 200, height: 100).onTapGesture {}.onHover { _ in })
        let chain = graph.hitTestTree().targets(at: inside)
        #expect(chain.count == 2)
        #expect(chain[0].id != chain[1].id)
        #expect(chain[0].frame == Rect3D(origin: Point3D(x: 300, y: 250), size: Size3D(width: 200, height: 100)))
    }

    // MARK: A click in a window at scale 1.5

    @Test func `a click at scale one point five hits what is under the cursor in points`() throws {
        let rig = WindowManagerRig()
        rig.system.initialContentScale = 1.5
        rig.system.initialScreenCoordinatesPerPoint = 1.5
        rig.system.monitors = [DisplayInfo(id: 1, width: 4000, height: 3000, contentScale: 1.5, screenCoordinatesPerPoint: 1.5, isPrimary: true)]
        let recorder = OneWindow.recorder
        recorder.taps = []
        let graph = AppGraph(app: OneWindow())
        defer { withExtendedLifetime(graph) {} }
        let window = try #require(rig.manager.launch(graph.outputs.entries.wrappedValue).first)

        // 800 x 600 points: the box is x 300...500, y 250...350 in points. 490 points is 735 screen coordinates.
        func click(atPoints point: Point3D) {
            let screen = Point3D(x: point.x * 1.5, y: point.y * 1.5)
            rig.system.fire(.pointerButton(button: 0, phase: .pressed, location: screen, time: 0, modifiers: []), for: window.handle)
            rig.system.fire(.pointerButton(button: 0, phase: .released, location: screen, time: 0, modifiers: []), for: window.handle)
            rig.loop.onWakeUp?()
        }
        click(atPoints: Point3D(x: 490, y: 300))
        #expect(recorder.taps == ["tap"])
        click(atPoints: Point3D(x: 520, y: 300))
        #expect(recorder.taps == ["tap"])
    }
}
