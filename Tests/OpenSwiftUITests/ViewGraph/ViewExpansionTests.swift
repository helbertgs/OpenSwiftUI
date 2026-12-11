//
// ViewExpansionTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

private struct Composite: View {
    var body: some View { Color.red }
}

private struct Nested: View {
    var body: some View { Composite() }
}

private struct Toggling: View {
    var flag: Bool
    var body: some View { Color(red: flag ? 1 : 0, green: 0, blue: 0) }
}

private struct Identity: ViewModifier {
    func body(content: Content) -> some View { content }
}

private struct BodyOfModifier: ViewModifier {
    var flag: Bool
    func body(content: Content) -> some View {
        content.modifier(Identity())
    }
}

private struct NoMakeView: View {
    typealias Body = Never
}

private struct NoMakeModifier: ViewModifier {
    typealias Body = Never
}

@MainActor @Suite("ViewExpansion")
struct ViewExpansionTests {
    let size = Size3D(width: 40, height: 30)

    @Test func `a composite view draws its body`() {
        let composite = displayList(of: Composite(), size: size)
        let direct = displayList(of: Color.red, size: size)

        #expect(composite.items.count == 1)
        #expect(composite.isEquivalent(to: direct))
        #expect(composite.colorFrames == [[0, 0, 40, 30]])
    }

    @Test func `composites nest`() {
        #expect(displayList(of: Nested(), size: size).isEquivalent(to: displayList(of: Color.red, size: size)))
    }

    @Test func `a composite follows its state`() {
        let graph = ViewGraph(rootView: Toggling(flag: false), size: size)
        let before = graph.displayList()
        graph.setRootView(Toggling(flag: true))
        let after = graph.displayList()

        #expect(after.1 > before.1)
        #expect(after.0.isEquivalent(to: displayList(of: Color(red: 1, green: 0, blue: 0), size: size)))
        #expect(!after.0.isEquivalent(to: before.0))
    }

    @Test func `a primitive view without make view traps`() async {
        await #expect(processExitsWith: .failure) {
            await MainActor.run { _ = ViewGraph(rootView: NoMakeView(), size: .zero) }
        }
    }

    @Test func `an identity modifier draws the unmodified view`() {
        let modified = displayList(of: Color.red.modifier(Identity()), size: size)
        #expect(modified.isEquivalent(to: displayList(of: Color.red, size: size)))
    }

    @Test func `a modifier can wrap the content inside its own body`() {
        let modified = displayList(of: Color.red.modifier(BodyOfModifier(flag: true)), size: size)
        #expect(modified.isEquivalent(to: displayList(of: Color.red, size: size)))
    }

    @Test func `a modifier of A composite view`() {
        let modified = displayList(of: Composite().modifier(Identity()), size: size)
        #expect(modified.isEquivalent(to: displayList(of: Color.red, size: size)))
    }

    @Test func `a primitive modifier without make view traps`() async {
        await #expect(processExitsWith: .failure) {
            await MainActor.run { _ = ViewGraph(rootView: Color.red.modifier(NoMakeModifier()), size: .zero) }
        }
    }
}
