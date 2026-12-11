//
// GestureStateMachineTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("Gesture state machines")
struct GestureStateMachineTests {
    private let window = Size3D(width: 800, height: 600)
    // The 200 x 100 box is centered in 800 x 600: x 300...500, y 250...350.
    private let inside = Point3D(x: 400, y: 300)

    private func graph(_ view: some View) -> ViewGraph {
        ViewGraph(rootView: view, size: window)
    }

    private func press(_ graph: ViewGraph, _ point: Point3D, time: Double = 0) {
        graph.send(.pointerButton(button: 0, phase: .pressed, location: point, time: time, modifiers: []))
    }

    private func release(_ graph: ViewGraph, _ point: Point3D, time: Double = 0) {
        graph.send(.pointerButton(button: 0, phase: .released, location: point, time: time, modifiers: []))
    }

    private func move(_ graph: ViewGraph, _ point: Point3D, time: Double = 0) {
        graph.send(.pointerMoved(location: point, time: time, modifiers: []))
    }

    private func box() -> some View {
        Color.red.frame(width: 200, height: 100)
    }

    @Test func `a TapGesture ends on release inside`() {
        let recorder = Recorder()
        let graph = graph(box().gesture(TapGesture().onEnded { recorder.taps.append("tap") }))
        press(graph, inside)
        #expect(recorder.taps.isEmpty)
        release(graph, inside)
        #expect(recorder.taps == ["tap"])
    }

    @Test func `a TapGesture fails when the pointer leaves before release`() {
        let recorder = Recorder()
        let graph = graph(box().gesture(TapGesture().onEnded { recorder.taps.append("tap") }))
        press(graph, inside)
        release(graph, Point3D(x: 10, y: 10))
        #expect(recorder.taps.isEmpty)
    }

    @Test func `a TapGesture with count two needs two quick taps`() {
        let recorder = Recorder()
        let graph = graph(box().gesture(TapGesture(count: 2).onEnded { recorder.taps.append("double") }))
        press(graph, inside, time: 1); release(graph, inside, time: 1.05)
        #expect(recorder.taps.isEmpty)
        press(graph, inside, time: 1.1); release(graph, inside, time: 1.15)
        #expect(recorder.taps == ["double"])
    }

    @Test func `a DragGesture reports changes after the minimum distance and ends on release`() {
        let recorder = Recorder()
        var ends: [DragGesture.Value] = []
        let graph = graph(box().gesture(
            DragGesture(minimumDistance: 5)
                .onChanged { _ in recorder.taps.append("changed") }
                .onEnded { ends.append($0) },
        ))
        press(graph, inside, time: 0)
        move(graph, Point3D(x: 402, y: 300), time: 0.1)
        #expect(recorder.taps.isEmpty)
        move(graph, Point3D(x: 420, y: 310), time: 0.2)
        #expect(recorder.taps == ["changed"])
        release(graph, Point3D(x: 420, y: 310), time: 0.3)
        #expect(ends.count == 1)
        #expect(ends[0].translation.width == 20)
        #expect(ends[0].translation.height == 10)
    }

    @Test func `a DragGesture released before the minimum distance never ends`() {
        var ends = 0
        let graph = graph(box().gesture(DragGesture(minimumDistance: 20).onEnded { _ in ends += 1 }))
        press(graph, inside)
        move(graph, Point3D(x: 405, y: 300), time: 0.1)
        release(graph, Point3D(x: 405, y: 300), time: 0.2)
        #expect(ends == 0)
    }

    @Test func `a deeper gesture wins over its parent and the parent is cancelled`() {
        let recorder = Recorder()
        let graph = graph(
            box()
                .gesture(DragGesture(minimumDistance: 1).onEnded { _ in recorder.taps.append("child") })
                .padding(100)
                .gesture(DragGesture(minimumDistance: 1).onEnded { _ in recorder.taps.append("parent") }),
        )
        press(graph, inside)
        move(graph, Point3D(x: 410, y: 300), time: 0.1)
        release(graph, Point3D(x: 410, y: 300), time: 0.2)
        #expect(recorder.taps == ["child"])
    }

    @Test func `a high priority gesture on the parent wins over the child`() {
        let recorder = Recorder()
        let graph = graph(
            box()
                .gesture(DragGesture(minimumDistance: 1).onEnded { _ in recorder.taps.append("child") })
                .padding(100)
                .highPriorityGesture(DragGesture(minimumDistance: 1).onEnded { _ in recorder.taps.append("parent") }),
        )
        press(graph, inside)
        move(graph, Point3D(x: 410, y: 300), time: 0.1)
        release(graph, Point3D(x: 410, y: 300), time: 0.2)
        #expect(recorder.taps == ["parent"])
    }

    @Test func `a simultaneous gesture on the parent runs along with the child`() {
        let recorder = Recorder()
        let graph = graph(
            box()
                .gesture(DragGesture(minimumDistance: 1).onEnded { _ in recorder.taps.append("child") })
                .padding(100)
                .simultaneousGesture(DragGesture(minimumDistance: 1).onEnded { _ in recorder.taps.append("parent") }),
        )
        press(graph, inside)
        move(graph, Point3D(x: 410, y: 300), time: 0.1)
        release(graph, Point3D(x: 410, y: 300), time: 0.2)
        #expect(Set(recorder.taps) == ["child", "parent"])
    }

    @Test func `a gesture claims the press so onTapGesture of the same press does not fire`() {
        let recorder = Recorder()
        let graph = graph(
            box()
                .onTapGesture { recorder.taps.append("onTap") }
                .gesture(TapGesture().onEnded { recorder.taps.append("gesture") }),
        )
        press(graph, inside)
        release(graph, inside)
        #expect(recorder.taps == ["gesture"])
    }

    @Test func `a mask without subviews shuts out the gestures of the children`() {
        let recorder = Recorder()
        let graph = graph(
            box()
                .gesture(TapGesture().onEnded { recorder.taps.append("child") })
                .padding(100)
                .gesture(TapGesture().onEnded { recorder.taps.append("parent") }, including: .gesture),
        )
        press(graph, inside)
        release(graph, inside)
        #expect(recorder.taps == ["parent"])
    }

    @Test func `a mask without gesture shuts out the gesture of the view itself`() {
        let recorder = Recorder()
        let graph = graph(box().gesture(TapGesture().onEnded { recorder.taps.append("self") }, including: .subviews))
        press(graph, inside)
        release(graph, inside)
        #expect(recorder.taps.isEmpty)
    }

    @Test func `a SequenceGesture needs the first gesture before the second`() {
        let recorder = Recorder()
        let graph = graph(box().gesture(
            TapGesture().sequenced(before: TapGesture()).onEnded { _ in recorder.taps.append("seq") },
        ))
        press(graph, inside, time: 1); release(graph, inside, time: 1.05)
        #expect(recorder.taps.isEmpty)
        press(graph, inside, time: 1.1); release(graph, inside, time: 1.15)
        #expect(recorder.taps == ["seq"])
    }

    @Test func `an ExclusiveGesture takes the first gesture that ends`() {
        var firsts = 0
        var seconds = 0
        let graph = graph(box().gesture(
            TapGesture().exclusively(before: TapGesture()).onEnded { value in
                switch value {
                case .first: firsts += 1
                case .second: seconds += 1
                }
            },
        ))
        press(graph, inside); release(graph, inside)
        #expect(firsts == 1)
        #expect(seconds == 0)
    }

    @Test func `MagnifyGesture and RotateGesture never fire`() {
        var fired = 0
        let graph = graph(box()
            .gesture(MagnifyGesture().onEnded { _ in fired += 1 })
            .gesture(RotateGesture().onEnded { _ in fired += 1 }))
        press(graph, inside); move(graph, Point3D(x: 450, y: 300), time: 0.1); release(graph, inside, time: 0.2)
        #expect(fired == 0)
    }
}
