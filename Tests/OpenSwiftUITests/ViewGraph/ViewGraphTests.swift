//
// ViewGraphTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor @Suite("ViewGraph")
struct ViewGraphTests {
    @Test func `a root color fills the proposal`() {
        let graph = ViewGraph(rootView: Color.red, size: Size3D(width: 100, height: 50))
        graph.updateOutputs(at: 0)
        let list = graph.displayList().0

        #expect(list.items.count == 1)
        #expect(list.colorFrames == [[0, 0, 100, 50]])
        guard case let .content(content) = list.items[0].value, case let .color(color) = content.value else {
            Issue.record("expected a color item")
            return
        }
        #expect(color == .of(.red))
        #expect(graph.size == Size3D(width: 100, height: 50))
    }

    @Test func `calling display list twice returns the same version`() {
        let graph = ViewGraph(rootView: Color.red, size: Size3D(width: 100, height: 50))
        let first = graph.displayList()
        let second = graph.displayList()
        graph.updateOutputs(at: 1)
        let third = graph.displayList()

        #expect(first.1 == second.1)
        #expect(first.1 == third.1)
        #expect(first.0 == second.0)
    }

    @Test func `the version increases when the list changes`() {
        let graph = ViewGraph(rootView: Color.red, size: Size3D(width: 100, height: 50))
        let before = graph.displayList()

        graph.setRootView(Color.blue)
        let afterColor = graph.displayList()
        #expect(afterColor.1 > before.1)

        graph.setProposedSize(Size3D(width: 40, height: 40))
        let afterSize = graph.displayList()
        #expect(afterSize.1 > afterColor.1)
        #expect(afterSize.0.colorFrames == [[0, 0, 40, 40]])

        // The same value again draws the same picture: no new version.
        graph.setRootView(Color.blue)
        #expect(graph.displayList().1 == afterSize.1)
    }

    @Test func `the root is centered in the proposal`() {
        let list = displayList(of: FixedBox(20, 10), size: Size3D(width: 100, height: 50))
        #expect(list.colorFrames == [[40, 20, 20, 10]])
    }

    @Test func `size that fits asks the root`() {
        let graph = ViewGraph(rootView: FixedBox(20, 10), size: Size3D(width: 100, height: 50))
        #expect(graph.sizeThatFits(Size3D(width: 5, height: 5)) == Size3D(width: 20, height: 10))
        let flexible = ViewGraph(rootView: Color.red)
        #expect(flexible.sizeThatFits(Size3D(width: 5, height: 7)) == Size3D(width: 5, height: 7))
    }

    @Test func `the environment reaches the views`() {
        struct Probe: View {
            typealias Body = Never
            static func _makeView(view _: _GraphValue<Probe>, inputs: _ViewInputs) -> _ViewOutputs {
                .makePrimitive(
                    name: "Probe", inputs: inputs,
                    layoutComputer: { .fixed(Size3D(width: 1, height: inputs.environment.wrappedValue.colorScheme == .dark ? 2 : 1)) },
                    draw: { [] },
                )
            }
        }
        let graph = ViewGraph(rootView: Probe(), size: Size3D(width: 10, height: 10))
        #expect(graph.sizeThatFits(.zero) == Size3D(width: 1, height: 1))

        var dark = EnvironmentValues()
        dark.colorScheme = .dark
        graph.setEnvironment(dark)

        #expect(graph.sizeThatFits(.zero) == Size3D(width: 1, height: 2))
    }

    @Test func `rendering forwards to the host`() throws {
        final class Host: ViewRendererHost {
            let viewGraph = ViewGraph(rootView: EmptyView())
            var displayScale: Double { 1 }
            var isRendering: Bool { false }
            var rendered: [DisplayList] = []
            var error: RenderingError?
            func invalidate() {}
            func render(interval _: Double, updateDisplayList _: Bool, targetTimestamp _: Double?) {}
            func render(_ list: DisplayList) throws(RenderingError) {
                if let error { throw error }
                rendered.append(list)
            }
        }
        let host = Host()
        let graph = ViewGraph(rootView: Color.red, size: Size3D(width: 8, height: 8))
        graph.rendererHost = host
        let (list, version) = graph.displayList()

        let next = graph.renderDisplayList(list, asynchronously: false, time: 0, nextTime: 5, targetTimestamp: nil, version: version, maxVersion: version)
        #expect(next == 5)
        #expect(host.rendered.count == 1)
        #expect(host.rendered[0] == list)
        #expect(graph.lastRenderError == nil)

        host.error = .invalidSize(.zero)
        _ = graph.renderDisplayList(list, asynchronously: false, time: 0, nextTime: 5, targetTimestamp: nil, version: version, maxVersion: version)
        #expect(graph.lastRenderError == .invalidSize(.zero))
    }

    @Test func `a graph list renders with the software backend`() throws {
        let size = Size3D(width: 30, height: 20)
        let graph = ViewGraph(rootView: HStack(spacing: 0) {
            Color.red
            Circle().fill(Color.blue)
            FontFixtures.text("A", size: 10)
        }, size: size)
        let surface = try Software.Renderer.render(graph.displayList().0, size: size, scale: 1)

        // The three children are about 10 points wide each: red on the left, blue in the middle.
        #expect(surface.pixel(x: 2, y: 10) == SoftwareTestSupport.red)
        #expect(surface.pixel(x: 15, y: 10)?.blue ?? 0 > 200)
        let text = SoftwareTestSupport.count(surface) { $0.alpha > 0 && $0.red == 0 && $0.green == 0 }
        #expect(text > 0, "the text and the circle both draw")
    }
}
