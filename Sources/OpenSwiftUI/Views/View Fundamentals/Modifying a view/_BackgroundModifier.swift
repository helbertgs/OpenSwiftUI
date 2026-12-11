//
// _BackgroundModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jul 23, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

public struct _BackgroundModifier<Background: View> {
    public var background: Background
    public var alignment: Alignment

    @inlinable public init(background: Background, alignment: Alignment = .center) {
        self.background = background
        self.alignment = alignment
    }
}

extension _BackgroundModifier: ViewModifier {
    public typealias Body = Never

    /// The background is laid out in the bounds of the content (proposed that size, placed by `alignment`) and
    /// drawn below it.
    public static func _makeView(
        modifier: _GraphValue<_BackgroundModifier<Background>>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        let graph = inputs.graph
        let attribute = modifier.attribute(in: graph)
        let background = _ViewOutputs.makeSecondary(
            name: "BackgroundModifier.background",
            view: graph.rule(name: "BackgroundModifier.view") { attribute.wrappedValue.background },
            alignment: graph.rule(name: "BackgroundModifier.alignment") {
                attribute.wrappedValue.alignment
            },
            inputs: inputs,
        )
        return .makeModifier(
            name: "BackgroundModifier", modifier: modifier, inputs: inputs, body: body,
            draw: { _, _, list in
                DisplayList(items: (background.displayList?.wrappedValue.items ?? []) + list.items)
            },
        )
    }
}
