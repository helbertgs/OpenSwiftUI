//
// BackgroundOverlayTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor @Suite("BackgroundOverlay")
struct BackgroundOverlayTests {
    private let twenty = Size3D(width: 20, height: 20)

    private func colors(_ list: DisplayList) -> [Color.Resolved] {
        list.leaves.compactMap { if case let .color(color) = $0.value { color } else { nil } }
    }

    // MARK: - Background

    @Test func `a background is drawn below the content`() {
        let list = displayList(of: FixedBox(20, 20, color: .red).background { FixedBox(10, 10, color: .blue) }, size: twenty)
        #expect(list.colorFrames == [[5, 5, 10, 10], [0, 0, 20, 20]])
        #expect(colors(list) == [.of(.blue), .of(.red)])
    }

    @Test func `a background is placed by its alignment`() {
        let list = displayList(of: FixedBox(20, 20).background(alignment: .topLeading) { FixedBox(10, 10, color: .blue) }, size: twenty)
        #expect(list.colorFrames == [[0, 0, 10, 10], [0, 0, 20, 20]])
        let trailing = displayList(of: FixedBox(20, 20).background(alignment: .bottomTrailing) { FixedBox(10, 10, color: .blue) }, size: twenty)
        #expect(trailing.colorFrames == [[10, 10, 10, 10], [0, 0, 20, 20]])
    }

    @Test func `a flexible background fills the content`() {
        let list = displayList(of: FixedBox(20, 30).background { Color.blue }, size: Size3D(width: 20, height: 30))
        #expect(list.colorFrames == [[0, 0, 20, 30], [0, 0, 20, 30]])
    }

    @Test func `a background does not change the layout`() {
        #expect(measure(FixedBox(10, 20).background { FixedBox(100, 100) }, .unspecified) == Size3D(width: 10, height: 20))
    }

    @Test func `a background is positioned with the content`() {
        // The padded box is at (5, 5); the background is laid out in the padded view (30 x 30 at (0, 0)).
        let list = displayList(of: FixedBox(20, 20).padding(5).background { Color.blue }, size: Size3D(width: 30, height: 30))
        #expect(list.colorFrames == [[0, 0, 30, 30], [5, 5, 20, 20]])
    }

    @Test func `a style background fills the bounds`() {
        let list = displayList(of: FixedBox(20, 20, color: .red).background(Color.blue), size: twenty)
        let leaves = list.leaves
        #expect(leaves.count == 2)
        guard case let .shape(path, _, .fill) = leaves[0].value else {
            Issue.record("expected a filled shape below the content")
            return
        }
        #expect(path.boundingRect == Rect3D(x: 0, y: 0, width: 20, height: 20))
        #expect(leaves[1].frame == Rect3D(x: 0, y: 0, width: 20, height: 20))
    }

    // MARK: - Overlay

    @Test func `an overlay is drawn above the content`() {
        let list = displayList(of: FixedBox(20, 20, color: .red).overlay { FixedBox(10, 10, color: .blue) }, size: twenty)
        #expect(list.colorFrames == [[0, 0, 20, 20], [5, 5, 10, 10]])
        #expect(colors(list) == [.of(.red), .of(.blue)])
    }

    @Test func `an overlay is placed by its alignment`() {
        let list = displayList(of: FixedBox(20, 20).overlay(alignment: .topTrailing) { FixedBox(10, 10, color: .blue) }, size: twenty)
        #expect(list.colorFrames == [[0, 0, 20, 20], [10, 0, 10, 10]])
    }

    @Test func `an overlay does not change the layout`() {
        #expect(measure(FixedBox(10, 20).overlay { FixedBox(100, 100) }, .unspecified) == Size3D(width: 10, height: 20))
    }

    @Test func `a style overlay fills the bounds`() {
        let list = displayList(of: FixedBox(20, 20).overlay(Color.blue), size: twenty)
        let leaves = list.leaves
        #expect(leaves.count == 2)
        guard case .color = leaves[0].value, case let .shape(path, _, .fill) = leaves[1].value else {
            Issue.record("expected the content and then a filled shape")
            return
        }
        #expect(path.boundingRect == Rect3D(x: 0, y: 0, width: 20, height: 20))
    }

    @Test func `a background and an overlay stack`() {
        let list = displayList(of: FixedBox(20, 20, color: .red)
            .background { FixedBox(4, 4, color: .green) }
            .overlay { FixedBox(2, 2, color: .blue) }, size: twenty)
        #expect(colors(list) == [.of(.green), .of(.red), .of(.blue)])
        #expect(list.colorFrames == [[8, 8, 4, 4], [0, 0, 20, 20], [9, 9, 2, 2]])
    }

    // MARK: - Border

    @Test func `a border is A stroked overlay inside the bounds`() {
        let list = displayList(of: FixedBox(20, 20).border(Color.blue, width: 2), size: twenty)
        let leaves = list.leaves
        #expect(leaves.count == 2)
        guard case let .shape(path, _, .stroke(stroke)) = leaves[1].value else {
            Issue.record("expected a stroke over the content")
            return
        }
        #expect(stroke.lineWidth == 2)
        // strokeBorder insets the rectangle by half the line width.
        #expect(path.boundingRect == Rect3D(x: 1, y: 1, width: 18, height: 18))
        #expect(measure(FixedBox(20, 20).border(Color.blue), .unspecified) == twenty)
    }

    @Test func `a border is one unit wide by default`() {
        let list = displayList(of: FixedBox(20, 20).border(Color.blue), size: twenty)
        guard case let .shape(_, _, .stroke(stroke)) = list.leaves[1].value else {
            Issue.record("expected a stroke")
            return
        }
        #expect(stroke.lineWidth == 1)
    }

    // MARK: - Updates

    @Test func `a background follows its value`() {
        struct Badge: View {
            var side: Double
            var body: some View { FixedBox(20, 20).background { FixedBox(side, side, color: .blue) } }
        }
        let graph = ViewGraph(rootView: Badge(side: 10), size: Size3D(width: 20, height: 20))
        #expect(graph.displayList().0.colorFrames == [[5, 5, 10, 10], [0, 0, 20, 20]])
        graph.setRootView(Badge(side: 4))
        #expect(graph.displayList().0.colorFrames == [[8, 8, 4, 4], [0, 0, 20, 20]])
    }
}
