//
// ContainerViewTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

private struct Three: View {
    var body: some View {
        FixedBox(10, 10, color: .red)
        FixedBox(10, 20, color: .green)
        FixedBox(10, 10, color: .blue)
    }
}

private struct Branch: View {
    var flag: Bool
    var color: Color = .red
    var body: some View {
        if flag {
            FixedBox(10, 10, color: color)
        } else {
            FixedBox(20, 20, color: .blue)
        }
    }
}

private struct BranchWithTuple: View {
    var flag: Bool
    var body: some View {
        if flag {
            FixedBox(10, 10, color: .red)
            FixedBox(10, 10, color: .green)
        } else {
            FixedBox(20, 20, color: .blue)
        }
    }
}

private struct Erased: View {
    var wide: Bool
    var color: Color = .red
    var body: some View {
        if wide {
            AnyView(FixedBox(30, 10, color: color))
        } else {
            AnyView(Color.green)
        }
    }
}

@MainActor @Suite("ContainerView")
struct ContainerViewTests {
    let size = Size3D(width: 100, height: 100)

    private func colors(_ list: DisplayList) -> [Color.Resolved] {
        list.leaves.compactMap { if case let .color(color) = $0.value { color } else { nil } }
    }

    // MARK: - TupleView

    @Test func `three children are laid out in order like AV stack`() {
        let list = displayList(of: Three(), size: size)

        // 10 + 20 + 10 high with two gaps of 8 = 56, centered in 100: the stack starts at y = 22.
        #expect(list.colorFrames == [[45, 22, 10, 10], [45, 40, 10, 20], [45, 68, 10, 10]])
        #expect(colors(list) == [.of(.red), .of(.green), .of(.blue)])
        #expect(measure(Three(), ProposedViewSize(width: 100, height: 100)) == Size3D(width: 10, height: 56))
    }

    @Test func `a tuple view value is A view`() {
        let tuple = TupleView((FixedBox(10, 10, color: .red), FixedBox(10, 10, color: .blue)))
        #expect(displayList(of: tuple, size: size).colorFrames == [[45, 36, 10, 10], [45, 54, 10, 10]])
    }

    @Test func `an empty view takes part in the order`() {
        struct WithEmpty: View {
            var body: some View {
                FixedBox(10, 10, color: .red)
                EmptyView()
                FixedBox(10, 10, color: .blue)
            }
        }
        // The empty view has no size but still gets its gaps, like a zero-size child of a VStack.
        #expect(displayList(of: WithEmpty(), size: size).colorFrames == [[45, 32, 10, 10], [45, 58, 10, 10]])
    }

    // MARK: - _ConditionalContent

    @Test func `the active branch is drawn`() {
        #expect(displayList(of: Branch(flag: true), size: size).colorFrames == [[45, 45, 10, 10]])
        #expect(displayList(of: Branch(flag: false), size: size).colorFrames == [[40, 40, 20, 20]])
    }

    @Test func `flipping the condition switches the branch`() {
        let graph = ViewGraph(rootView: Branch(flag: true), size: size)
        let first = graph.displayList()
        #expect(colors(first.0) == [.of(.red)])

        graph.setRootView(Branch(flag: false))
        let second = graph.displayList()
        #expect(second.0.colorFrames == [[40, 40, 20, 20]])
        #expect(colors(second.0) == [.of(.blue)])
        #expect(second.1 > first.1)

        graph.setRootView(Branch(flag: true))
        let third = graph.displayList()
        #expect(third.0.colorFrames == [[45, 45, 10, 10]])
        #expect(colors(third.0) == [.of(.red)])
    }

    @Test func `a branch can hold several children`() {
        let graph = ViewGraph(rootView: BranchWithTuple(flag: true), size: size)
        #expect(graph.displayList().0.colorFrames == [[45, 36, 10, 10], [45, 54, 10, 10]])
        graph.setRootView(BranchWithTuple(flag: false))
        #expect(graph.displayList().0.colorFrames == [[40, 40, 20, 20]])
        graph.setRootView(BranchWithTuple(flag: true))
        #expect(graph.displayList().0.colorFrames == [[45, 36, 10, 10], [45, 54, 10, 10]])
    }

    @Test func `a value change inside A branch does not rebuild`() {
        let graph = ViewGraph(rootView: Branch(flag: true, color: .red), size: size)
        _ = graph.displayList()
        let attributes = graph.graph.arena.count

        graph.setRootView(Branch(flag: true, color: .blue))
        let list = graph.displayList().0

        #expect(colors(list) == [.of(.blue)])
        #expect(graph.graph.arena.count == attributes, "the same branch must be updated, not rebuilt")

        graph.setRootView(Branch(flag: false, color: .blue))
        _ = graph.displayList()
        #expect(graph.graph.arena.count > attributes, "a new branch is built")
    }

    // MARK: - AnyView

    @Test func `any view exposes the wrapped view`() {
        #expect(displayList(of: AnyView(FixedBox(30, 10)), size: size).colorFrames == [[35, 45, 30, 10]])
        #expect(measure(AnyView(FixedBox(30, 10)), .unspecified) == Size3D(width: 30, height: 10))
    }

    @Test func `changing the wrapped type rebuilds the subtree`() {
        let graph = ViewGraph(rootView: Erased(wide: true), size: size)
        #expect(graph.displayList().0.colorFrames == [[35, 45, 30, 10]])

        graph.setRootView(Erased(wide: false))
        let green = graph.displayList().0
        #expect(green.colorFrames == [[0, 0, 100, 100]])
        #expect(colors(green) == [.of(.green)])

        graph.setRootView(Erased(wide: true))
        #expect(graph.displayList().0.colorFrames == [[35, 45, 30, 10]])
    }

    @Test func `changing the value inside any view does not rebuild`() {
        let graph = ViewGraph(rootView: Erased(wide: true, color: .red), size: size)
        _ = graph.displayList()
        let attributes = graph.graph.arena.count

        graph.setRootView(Erased(wide: true, color: .blue))

        #expect(colors(graph.displayList().0) == [.of(.blue)])
        #expect(graph.graph.arena.count == attributes)
    }
}
