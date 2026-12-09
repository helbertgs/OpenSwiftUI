//
// ZStack.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// A view that overlays its children, aligning them in both axes.
///
/// The `ZStack` assigns each successive child view a higher z-axis value than the one before it, meaning later
/// children appear "on top" of earlier ones. The stack sizes itself to fit its largest child in each dimension.
///
///     ZStack {
///         Color.red.frame(width: 10, height: 10)
///         Color.blue.frame(width: 20, height: 20)
///     }
public struct ZStack<Content> where Content : View {

    public var _tree: _VariadicView.Tree<_ZStackLayout, Content>

    /// Creates an instance with the given alignment.
    ///
    /// - Parameters:
    ///   - alignment: The guide for aligning the subviews in this stack. This guide has the same vertical screen
    ///     coordinate for every subview.
    ///   - content: A view builder that creates the content of this stack.
    @inlinable
    public init(alignment: Alignment = .center, @ViewBuilder content: () -> Content) {
        _tree = .init(_ZStackLayout(alignment: alignment)) {
            content()
        }
    }
}

/// The layout root of a ``ZStack``.
@frozen
public struct _ZStackLayout {

    public var alignment: Alignment

    @inlinable
    public init(alignment: Alignment = .center) {
        self.alignment = alignment
    }
}

extension _ZStackLayout : _VariadicView_Root {
}

extension ZStack : View {

    public typealias Body = Never

    /// Every child is proposed the stack's proposal, the stack is as big as its biggest child in each dimension,
    /// and each child is placed by `alignment`. Children are drawn in declaration order: the first is at the bottom.
    public static func _makeView(view: _GraphValue<ZStack<Content>>, inputs: _ViewInputs) -> _ViewOutputs {
        let graph = inputs.graph
        return .makeContainer(
            content: graph.rule(name: "ZStack.content") { view.wrappedValue._tree.content },
            arrangement: graph.rule(name: "ZStack.arrangement") {
                ContainerArrangement(kind: .layered(view.wrappedValue._tree.root.alignment), spacing: nil)
            },
            inputs: inputs
        )
    }
}
