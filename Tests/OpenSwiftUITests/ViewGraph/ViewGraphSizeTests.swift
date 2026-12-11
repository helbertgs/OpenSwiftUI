//
// ViewGraphSizeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("ViewGraphSize")
struct ViewGraphSizeTests {
    private func graph(_ view: some View) -> ViewGraph {
        ViewGraph(rootView: view)
    }

    private func window(_ scene: some Scene) -> (WindowConfiguration, ViewGraph) {
        let fixture = SceneFixture(scene)
        let entry = fixture.outputs.entries.wrappedValue[0]
        let host = entry.makeRoot(entry.environment)
        return (WindowConfiguration(entry), host.viewGraph)
    }

    // MARK: Minimum, ideal, maximum

    @Test func `a fixed frame has the same minimum ideal and maximum`() {
        let graph = graph(Color.red.frame(width: 50, height: 30))

        #expect(graph.minimumSize() == Size3D(width: 50, height: 30))
        #expect(graph.idealSize() == Size3D(width: 50, height: 30))
        #expect(graph.maximumSize() == Size3D(width: 50, height: 30))
    }

    @Test func `a flexible frame reports its minimum ideal and maximum`() {
        let graph = graph(
            Color.red.frame(minWidth: 20, idealWidth: 40, maxWidth: 80, minHeight: 10, idealHeight: 20, maxHeight: 60),
        )

        #expect(graph.minimumSize() == Size3D(width: 20, height: 10))
        #expect(graph.idealSize() == Size3D(width: 40, height: 20))
        #expect(graph.maximumSize() == Size3D(width: 80, height: 60))
    }

    @Test func `a proposal is answered like any view`() {
        let graph = graph(Color.red.frame(minWidth: 20, idealWidth: 40, maxWidth: 80, minHeight: 10, idealHeight: 20, maxHeight: 60))

        #expect(graph.sizeThatFits(Size3D(width: 50, height: 30)) == Size3D(width: 50, height: 30))
        #expect(graph.sizeThatFits(Size3D(width: 500, height: 500)) == Size3D(width: 80, height: 60))
    }

    @Test func `insets are taken from the proposal and added back`() {
        let computer = LayoutComputer { proposal in
            Size3D(width: min(proposal.width ?? 100, 100), height: min(proposal.height ?? 100, 100))
        }
        let insets = EdgeInsets(top: 10, leading: 5, bottom: 10, trailing: 5)

        let size = ViewGraph.sizeThatFits(Size3D(width: 50, height: 60), layoutComputer: computer, insets: insets)

        #expect(size == Size3D(width: 50, height: 60))
        #expect(ViewGraph.sizeThatFits(Size3D(width: 500, height: 500), layoutComputer: computer, insets: insets) == Size3D(width: 110, height: 120))
    }

    // MARK: WindowLayoutRoot

    @Test func `the window layout root asks the content`() {
        let root = WindowLayoutRoot(viewGraph: graph(Color.red.frame(width: 50, height: 30)))

        #expect(root.sizeThatFits(.unspecified) == Size3D(width: 50, height: 30))
        #expect(root.sizeThatFits(.zero) == Size3D(width: 50, height: 30))
    }

    @Test func `a window layout root without content measures zero`() {
        #expect(WindowLayoutRoot().sizeThatFits(.unspecified) == .zero)
    }

    // MARK: Initial size of a window

    @Test func `without default size the window opens at the ideal size of the content`() {
        let (configuration, content) = window(Window("W", id: "w") { Color.red.frame(width: 50, height: 30) })

        #expect(configuration.initialSize(content: content) == Size3D(width: 50, height: 30))
    }

    @Test func `default size wins over the content`() {
        let (configuration, content) = window(
            Window("W", id: "w") { Color.red.frame(width: 50, height: 30) }.defaultSize(width: 300, height: 200),
        )

        #expect(configuration.initialSize(content: content) == Size3D(width: 300, height: 200))
    }

    @Test func `a content that measures zero opens at the fallback size`() {
        let (configuration, content) = window(Window("W", id: "w") { EmptyView() })

        #expect(configuration.initialSize(content: content) == WindowConfiguration.fallbackSize)
        #expect(WindowConfiguration.fallbackSize == Size3D(width: 800, height: 600))
    }

    @Test func `the initial size is limited to the visible area of the monitor`() {
        let (configuration, content) = window(Window("W", id: "w") { Color.red.frame(width: 2000, height: 1500) })

        #expect(configuration.initialSize(content: content, visibleArea: Size3D(width: 1920, height: 1040)) == Size3D(width: 1920, height: 1040))
    }

    @Test func `content size resizability keeps the minimum and maximum of the size`() {
        let (configuration, content) = window(
            Window("W", id: "w") { Color.red.frame(width: 50, height: 30) }
                .defaultSize(width: 200, height: 100)
                .windowResizability(.contentSize),
        )

        #expect(configuration.initialSize(content: content) == Size3D(width: 200, height: 100))
        #expect(!configuration.isResizable)
    }
}
