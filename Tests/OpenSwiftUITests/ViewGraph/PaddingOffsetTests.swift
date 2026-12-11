//
// PaddingOffsetTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor @Suite("PaddingOffset")
struct PaddingOffsetTests {
    // MARK: - Padding

    @Test func `padding grows the size by the default amount`() {
        // nil length is 16 on every edge.
        #expect(measure(FixedBox(10, 10).padding(), .unspecified) == Size3D(width: 42, height: 42))
        #expect(measure(FixedBox(10, 10).padding(.horizontal), .unspecified) == Size3D(width: 42, height: 10))
        #expect(measure(FixedBox(10, 10).padding(.top, 4), .unspecified) == Size3D(width: 10, height: 14))
    }

    @Test func `padding reduces the proposal`() {
        let view = Color.red.padding(10)
        #expect(measure(view, ProposedViewSize(width: 100, height: 60)) == Size3D(width: 100, height: 60))
        let list = displayList(of: view, size: Size3D(width: 100, height: 60))
        #expect(list.colorFrames == [[10, 10, 80, 40]])
    }

    @Test func `padding never proposes A negative size`() {
        let view = Color.red.padding(30)
        #expect(measure(view, ProposedViewSize(width: 20, height: 20)) == Size3D(width: 60, height: 60))
    }

    @Test func `padding places the content by the leading and top insets`() {
        let insets = EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4)
        let view = FixedBox(10, 10).padding(insets)
        #expect(measure(view, .unspecified) == Size3D(width: 16, height: 14))
        #expect(displayList(of: view, size: Size3D(width: 16, height: 14)).colorFrames == [[2, 1, 10, 10]])
    }

    @Test func `padding on selected edges`() {
        let view = FixedBox(10, 10).padding([.leading, .bottom], 5)
        #expect(measure(view, .unspecified) == Size3D(width: 15, height: 15))
        #expect(displayList(of: view, size: Size3D(width: 15, height: 15)).colorFrames == [[5, 0, 10, 10]])
    }

    @Test func `padding moves the neighbours in A stack`() {
        let list = displayList(of: HStack(spacing: 0) {
            FixedBox(10, 10).padding(.horizontal, 5)
            FixedBox(10, 10, color: .blue)
        }, size: Size3D(width: 30, height: 10))
        #expect(list.colorFrames == [[5, 0, 10, 10], [20, 0, 10, 10]])
    }

    // MARK: - Offset

    @Test func `offset moves the drawing by A translation`() throws {
        let list = displayList(of: FixedBox(10, 10).offset(x: 5, y: 7), size: Size3D(width: 10, height: 10))
        let item = try #require(list.items.first)
        guard case let .effect(.transform(transform), inner) = item.value else {
            Issue.record("expected a transform effect")
            return
        }
        #expect(transform == AffineTransform3D.translation(x: 5, y: 7))
        #expect(item.frame == Rect3D(x: 5, y: 7, width: 10, height: 10))
        #expect(inner.colorFrames == [[0, 0, 10, 10]])
    }

    @Test func `offset does not change the layout`() {
        #expect(measure(FixedBox(10, 10).offset(x: 50, y: 50), .unspecified) == Size3D(width: 10, height: 10))
        let list = displayList(of: HStack(spacing: 0) {
            FixedBox(10, 10).offset(x: 100)
            FixedBox(10, 10, color: .blue)
        }, size: Size3D(width: 20, height: 10))
        // The neighbour stays at x = 10 whatever the offset of the first box.
        #expect(list.colorFrames == [[0, 0, 10, 10], [10, 0, 10, 10]])
        #expect(list.items[0].frame == Rect3D(x: 100, y: 0, width: 10, height: 10))
    }

    @Test func `offset by A size and A point`() {
        let bySize = displayList(of: FixedBox(10, 10).offset(Size3D(width: 3, height: 4)), size: Size3D(width: 10, height: 10))
        let byPoint = displayList(of: FixedBox(10, 10).offset(Point3D(x: 3, y: 4)), size: Size3D(width: 10, height: 10))
        #expect(bySize.items[0].frame == Rect3D(x: 3, y: 4, width: 10, height: 10))
        #expect(bySize.isEquivalent(to: byPoint))
    }
}
