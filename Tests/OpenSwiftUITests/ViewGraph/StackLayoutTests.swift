//
// StackLayoutTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Most tests use `FixedBox` (a fixed-size primitive); the `Literal` ones use `Color.red.frame(width:height:)`.
@MainActor @Suite("StackLayout")
struct StackLayoutTests {
    private func colors(_ list: DisplayList) -> [Color.Resolved] {
        list.leaves.compactMap { if case let .color(color) = $0.value { color } else { nil } }
    }

    // MARK: - ZStack

    @Test func `AZ stack is as big as its biggest child`() {
        let stack = ZStack {
            FixedBox(10, 10, color: .red)
            FixedBox(20, 20, color: .blue)
        }
        #expect(measure(stack, ProposedViewSize(width: 100, height: 100)) == Size3D(width: 20, height: 20))
        #expect(measure(stack, .unspecified) == Size3D(width: 20, height: 20))
    }

    @Test func `AZ stack centers its children by default`() {
        let list = displayList(of: ZStack {
            FixedBox(10, 10, color: .red)
            FixedBox(20, 20, color: .blue)
        }, size: Size3D(width: 20, height: 20))

        #expect(list.colorFrames == [[5, 5, 10, 10], [0, 0, 20, 20]])
    }

    @Test func `AZ stack aligns to the top leading`() {
        let list = displayList(of: ZStack(alignment: .topLeading) {
            FixedBox(10, 10, color: .red)
            FixedBox(20, 20, color: .blue)
        }, size: Size3D(width: 20, height: 20))

        #expect(list.colorFrames == [[0, 0, 10, 10], [0, 0, 20, 20]])
    }

    @Test(arguments: [
        (Alignment.topLeading, 0.0, 0.0), (Alignment.top, 5, 0), (Alignment.topTrailing, 10, 0),
        (Alignment.leading, 0, 5), (Alignment.center, 5, 5), (Alignment.trailing, 10, 5),
        (Alignment.bottomLeading, 0, 10), (Alignment.bottom, 5, 10), (Alignment.bottomTrailing, 10, 10),
    ])
    func `all nine alignments place the small child`(alignment: Alignment, x: Double, y: Double) {
        let list = displayList(of: ZStack(alignment: alignment) {
            FixedBox(10, 10, color: .red)
            FixedBox(20, 20, color: .blue)
        }, size: Size3D(width: 20, height: 20))

        #expect(list.colorFrames[0] == [x, y, 10, 10])
        #expect(list.colorFrames[1] == [0, 0, 20, 20])
    }

    @Test func `the first child of AZ stack is at the bottom`() {
        let list = displayList(of: ZStack {
            FixedBox(10, 10, color: .red)
            FixedBox(10, 10, color: .green)
            FixedBox(10, 10, color: .blue)
        }, size: Size3D(width: 10, height: 10))

        #expect(colors(list) == [.of(.red), .of(.green), .of(.blue)])
    }

    @Test func `a flexible child fills AZ stack`() {
        let list = displayList(of: ZStack {
            Color.red
            FixedBox(10, 10, color: .blue)
        }, size: Size3D(width: 50, height: 40))

        #expect(list.colorFrames == [[0, 0, 50, 40], [20, 15, 10, 10]])
    }

    @Test func `AZ stack is centered in the graph`() {
        let list = displayList(of: ZStack {
            FixedBox(10, 10, color: .red)
            FixedBox(20, 20, color: .blue)
        }, size: Size3D(width: 100, height: 100))

        #expect(list.colorFrames == [[45, 45, 10, 10], [40, 40, 20, 20]])
    }

    // MARK: - Literal examples with the frame modifier

    @Test func `literal Z stack with frames`() {
        let stack = ZStack {
            Color.red.frame(width: 10, height: 10)
            Color.blue.frame(width: 20, height: 20)
        }
        #expect(measure(stack, ProposedViewSize(width: 100, height: 100)) == Size3D(width: 20, height: 20))
        #expect(displayList(of: stack, size: Size3D(width: 20, height: 20)).colorFrames == [[5, 5, 10, 10], [0, 0, 20, 20]])

        let leading = ZStack(alignment: .topLeading) {
            Color.red.frame(width: 10, height: 10)
            Color.blue.frame(width: 20, height: 20)
        }
        #expect(displayList(of: leading, size: Size3D(width: 20, height: 20)).colorFrames == [[0, 0, 10, 10], [0, 0, 20, 20]])
    }

    @Test func `literal H stack with frames`() {
        let stack = HStack {
            Color.red.frame(width: 10, height: 10)
            Color.green.frame(width: 20, height: 30)
            Color.blue.frame(width: 10, height: 20)
        }
        #expect(measure(stack, ProposedViewSize(width: 200, height: 100)) == Size3D(width: 56, height: 30))
        #expect(displayList(of: stack, size: Size3D(width: 200, height: 100)).colorFrames == [[72, 45, 10, 10], [90, 35, 20, 30], [118, 40, 10, 20]])
    }

    @Test func `literal V stack with frames`() {
        let stack = VStack(alignment: .leading) {
            Color.red.frame(width: 10, height: 10)
            Color.blue.frame(width: 30, height: 20)
        }
        #expect(measure(stack, .unspecified) == Size3D(width: 30, height: 38))
        #expect(displayList(of: stack, size: Size3D(width: 100, height: 100)).colorFrames == [[35, 31, 10, 10], [35, 49, 30, 20]])
    }

    // MARK: - HStack

    @Test func `three fixed children of an H stack use the default spacing`() {
        let stack = HStack {
            FixedBox(10, 10, color: .red)
            FixedBox(20, 30, color: .green)
            FixedBox(10, 20, color: .blue)
        }
        // 10 + 20 + 10 wide with two gaps of 8 = 56; 30 high.
        #expect(measure(stack, ProposedViewSize(width: 200, height: 100)) == Size3D(width: 56, height: 30))
        let list = displayList(of: stack, size: Size3D(width: 200, height: 100))
        // The stack is centered at (72, 35); children are centered vertically in its 30 points.
        #expect(list.colorFrames == [[72, 45, 10, 10], [90, 35, 20, 30], [118, 40, 10, 20]])
        #expect(colors(list) == [.of(.red), .of(.green), .of(.blue)])
    }

    @Test func `an H stack spacing can be changed`() {
        let stack = HStack(spacing: 2) {
            FixedBox(10, 10)
            FixedBox(10, 10)
        }
        #expect(measure(stack, .unspecified) == Size3D(width: 22, height: 10))
        #expect(measure(HStack(spacing: 0) { FixedBox(10, 10); FixedBox(10, 10) }, .unspecified) == Size3D(width: 20, height: 10))
    }

    @Test func `a flexible color takes the remainder of an H stack`() {
        let list = displayList(of: HStack {
            FixedBox(30, 10, color: .red)
            Color.blue
        }, size: Size3D(width: 100, height: 50))

        // 100 - 30 - 8 = 62 for the color, which also takes the full height; the box is centered vertically.
        #expect(list.colorFrames == [[0, 20, 30, 10], [38, 0, 62, 50]])
    }

    @Test func `two flexible colors share an H stack equally`() {
        let list = displayList(of: HStack {
            Color.red
            Color.blue
        }, size: Size3D(width: 100, height: 50))

        #expect(list.colorFrames == [[0, 0, 46, 50], [54, 0, 46, 50]])
    }

    @Test func `the least flexible child is offered space first`() {
        // A flexible color comes first in the stack, but the fixed box is offered its space before it.
        let list = displayList(of: HStack {
            Color.red
            FixedBox(40, 10, color: .blue)
            Color.green
        }, size: Size3D(width: 100, height: 20))

        // 100 - 2 * 8 = 84; the box takes 40, the two colors share 44.
        #expect(list.colorFrames == [[0, 0, 22, 20], [30, 5, 40, 10], [78, 0, 22, 20]])
    }

    @Test func `an H stack without children is empty`() {
        #expect(measure(HStack { EmptyView() }, .unspecified) == Size3D(width: 0, height: 0))
    }

    @Test func `an H stack aligns its children vertically`() {
        let top = displayList(of: HStack(alignment: .top) {
            FixedBox(10, 10)
            FixedBox(10, 30)
        }, size: Size3D(width: 28, height: 30))
        #expect(top.colorFrames == [[0, 0, 10, 10], [18, 0, 10, 30]])

        let bottom = displayList(of: HStack(alignment: .bottom) {
            FixedBox(10, 10)
            FixedBox(10, 30)
        }, size: Size3D(width: 28, height: 30))
        #expect(bottom.colorFrames == [[0, 20, 10, 10], [18, 0, 10, 30]])
    }

    // MARK: - VStack

    @Test func `AV stack stacks its children`() {
        let stack = VStack {
            FixedBox(10, 10, color: .red)
            FixedBox(30, 20, color: .blue)
        }
        #expect(measure(stack, .unspecified) == Size3D(width: 30, height: 38))
        let list = displayList(of: stack, size: Size3D(width: 100, height: 100))
        // Centered at (35, 31); the narrow child is centered in the 30 points.
        #expect(list.colorFrames == [[45, 31, 10, 10], [35, 49, 30, 20]])
    }

    @Test func `a leading V stack aligns to the leading edge`() {
        let leading = displayList(of: VStack(alignment: .leading) {
            FixedBox(10, 10)
            FixedBox(30, 20)
        }, size: Size3D(width: 100, height: 100))
        #expect(leading.colorFrames == [[35, 31, 10, 10], [35, 49, 30, 20]])

        let trailing = displayList(of: VStack(alignment: .trailing) {
            FixedBox(10, 10)
            FixedBox(30, 20)
        }, size: Size3D(width: 100, height: 100))
        #expect(trailing.colorFrames == [[55, 31, 10, 10], [35, 49, 30, 20]])
    }

    @Test func `a flexible color takes the remainder of AV stack`() {
        let list = displayList(of: VStack(spacing: 4) {
            FixedBox(10, 10)
            Color.blue
        }, size: Size3D(width: 40, height: 50))

        #expect(list.colorFrames == [[15, 0, 10, 10], [0, 14, 40, 36]])
    }

    // MARK: - Nesting

    @Test func `stacks nest`() {
        let list = displayList(of: VStack(spacing: 0) {
            HStack(spacing: 0) {
                FixedBox(10, 10, color: .red)
                FixedBox(10, 10, color: .green)
            }
            ZStack(alignment: .leading) {
                FixedBox(20, 5, color: .blue)
            }
        }, size: Size3D(width: 20, height: 15))

        #expect(list.colorFrames == [[0, 0, 10, 10], [10, 0, 10, 10], [0, 10, 20, 5]])
    }

    @Test func `a stack follows its content`() {
        struct Row: View {
            var wide: Bool
            var body: some View {
                HStack(spacing: 0) {
                    FixedBox(wide ? 30 : 10, 10)
                    FixedBox(10, 10)
                }
            }
        }
        let graph = ViewGraph(rootView: Row(wide: false), size: Size3D(width: 100, height: 10))
        #expect(graph.displayList().0.colorFrames == [[40, 0, 10, 10], [50, 0, 10, 10]])
        let attributes = graph.graph.arena.count

        graph.setRootView(Row(wide: true))
        #expect(graph.displayList().0.colorFrames == [[30, 0, 30, 10], [60, 0, 10, 10]])
        #expect(graph.graph.arena.count == attributes)
    }

    @Test func `a canvas is drawn at its place in A stack`() {
        let canvas = Canvas { context, size in
            context.fill(Rectangle().path(in: Rect3D(origin: .zero, size: size)), with: .color(.red))
        }
        let list = displayList(of: HStack(spacing: 0) {
            FixedBox(10, 20)
            canvas
        }, size: Size3D(width: 30, height: 20))

        guard case let .effect(.transform(transform), _) = list.items[1].value else {
            Issue.record("expected the canvas sub-list")
            return
        }
        #expect(transform == AffineTransform3D.identity.translated(by: Vector3D(x: 10, y: 0, z: 0)))
        #expect(list.items[1].frame == Rect3D(x: 10, y: 0, width: 20, height: 20))
    }
}
