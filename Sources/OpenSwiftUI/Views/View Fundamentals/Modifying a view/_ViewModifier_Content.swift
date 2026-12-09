//
// _ViewModifier_Content.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 21, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

public struct _ViewModifier_Content<Modifier> : View where Modifier: ViewModifier {

    // MARK: - Type Alias.

    public typealias Body = Never

    // MARK: - Property(ies).

    /// Builds the outputs of the view that the modifier is applied to. `nil` for a content that was never
    /// connected to a view.
    let contentBody: ((_Graph, _ViewInputs) -> _ViewOutputs)?

    public var body: Never { fatalError("primitive view \(Self.self) has no body") }

    // MARK: - Constructor(s).

    init(contentBody: ((_Graph, _ViewInputs) -> _ViewOutputs)? = nil) {
        self.contentBody = contentBody
    }

    // MARK: - Static Function(s).

    /// Routes back to the `body` closure that `ViewModifier._makeView` was given: the content is the modified view.
    public static func _makeView(view: _GraphValue<_ViewModifier_Content<Modifier>>, inputs: _ViewInputs) -> _ViewOutputs {
        guard let contentBody = view.wrappedValue.contentBody else {
            fatalError("_ViewModifier_Content used outside of a modifier's body")
        }
        return contentBody(_Graph(inputs.graph), inputs)
    }
}
