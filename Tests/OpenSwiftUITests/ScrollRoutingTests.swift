//
// ScrollRoutingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("Scroll routing")
struct ScrollRoutingTests {
    // The content is 100 points wide and starts at the left edge.
    private let center = Point3D(x: 50, y: 300)

    @MainActor
    final class Taps { var seen: [String] = [] }

    /// A viewport of 800 x 600 over 2000 points of content.
    private func tall(_ taps: Taps) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                Color.red.frame(width: 100, height: 1000).onTapGesture { taps.seen.append("red") }
                Color.blue.frame(width: 100, height: 1000).onTapGesture { taps.seen.append("blue") }
            }
        }
    }

    private func graph(_ view: some View) -> ViewGraph {
        ViewGraph(rootView: view, size: Size3D(width: 800, height: 600))
    }

    private func wheel(_ graph: ViewGraph, dy: Double, dx: Double = 0, at point: Point3D? = nil) {
        graph.send(.scroll(deltaX: dx, deltaY: dy, location: point ?? center, time: 0, modifiers: []))
    }

    private func click(_ graph: ViewGraph) {
        graph.send(.pointerButton(button: 0, phase: .pressed, location: center, time: 0, modifiers: []))
        graph.send(.pointerButton(button: 0, phase: .released, location: center, time: 0, modifiers: []))
    }

    @Test func `the wheel moves the content under the pointer and stops at the end`() {
        let taps = Taps()
        let graph = graph(tall(taps))
        _ = graph.hitTestTree()
        click(graph)
        for _ in 0 ..< 20 { wheel(graph, dy: -1) }
        click(graph)
        for _ in 0 ..< 40 { wheel(graph, dy: -1) }
        click(graph)
        for _ in 0 ..< 80 { wheel(graph, dy: 1) }
        click(graph)
        #expect(taps.seen == ["red", "blue", "blue", "red"], "\(taps.seen)")
    }

    @Test func `the wheel scrolls the metrics of the scroll view`() {
        let metrics = ScrollMetrics()
        var offset = 0.0
        let binding = Binding(get: { offset }, set: { offset = $0 })
        let modifier = _ScrollModifier(axis: .vertical, offset: binding, metrics: metrics)
        metrics.contentLength = 2000
        metrics.viewportLength = 600
        #expect(modifier.scrollBy(dx: 0, dy: -51))
        #expect(offset == 51)
        #expect(!modifier.scrollBy(dx: 0, dy: 51 * 3) == false)
        #expect(offset == 0)
        #expect(!modifier.scrollBy(dx: 0, dy: 51))
        for _ in 0 ..< 40 { _ = modifier.scrollBy(dx: 0, dy: -51) }
        #expect(offset == 1400)
        #expect(!modifier.scrollBy(dx: 0, dy: -51))
    }

    @Test func `a horizontal scroll view uses dx`() {
        let metrics = ScrollMetrics()
        var offset = 0.0
        let modifier = _ScrollModifier(axis: .horizontal, offset: Binding(get: { offset }, set: { offset = $0 }), metrics: metrics)
        metrics.contentLength = 1000
        metrics.viewportLength = 400
        #expect(!modifier.scrollBy(dx: 0, dy: -51))
        #expect(modifier.scrollBy(dx: 51, dy: 0))
        #expect(offset == 51)
    }

    @Test func `at the limit the wheel goes to the scroll view around`() {
        let metrics = ScrollMetrics()
        var inner = 0.0, outer = 0.0
        let innerMod = _ScrollModifier(axis: .vertical, offset: Binding(get: { inner }, set: { inner = $0 }), metrics: metrics)
        let outerMod = _ScrollModifier(axis: .vertical, offset: Binding(get: { outer }, set: { outer = $0 }), metrics: metrics)
        metrics.contentLength = 700
        metrics.viewportLength = 600
        let handlers = [innerMod, outerMod].map { mod in ScrollHandler { dx, dy in mod.scrollBy(dx: dx, dy: dy) } }
        // The router asks from the deepest: the inner one has 100 points of travel.
        var order: [Int] = []
        for _ in 0 ..< 4 {
            for (index, handler) in handlers.enumerated() where handler.scrollBy(0, -51) {
                order.append(index)
                break
            }
        }
        #expect(order == [0, 0, 1, 1])
    }

    @Test func `a scroll view is a clipped target and the wheel outside it does nothing`() {
        let taps = Taps()
        let graph = graph(tall(taps).frame(width: 400, height: 300))
        let tree = graph.hitTestTree()
        #expect(tree.root?.clipsToFrame == true)
        #expect(tree.root?.handlers.scroll != nil)
        #expect(tree.targets(at: Point3D(x: 10, y: 10)).isEmpty)
    }
}
