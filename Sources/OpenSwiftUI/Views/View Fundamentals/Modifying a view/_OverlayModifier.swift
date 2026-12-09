//
// _OverlayModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

public struct _OverlayModifier<Overlay> where Overlay : View {

    public var overlay: Overlay
    public var alignment: Alignment

    @inlinable public init(overlay: Overlay, alignment: Alignment = .center) {
        self.overlay = overlay
        self.alignment = alignment
    }
}

extension _OverlayModifier : ViewModifier {

    public typealias Body = Never

    /// The overlay is laid out in the bounds of the content (proposed that size, placed by `alignment`) and
    /// drawn above it.
    public static func _makeView(
        modifier: _GraphValue<_OverlayModifier<Overlay>>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs) -> _ViewOutputs {
            let graph = inputs.graph
            let attribute = modifier.attribute(in: graph)
            let overlay = _ViewOutputs.makeSecondary(
                name: "OverlayModifier.overlay",
                view: graph.rule(name: "OverlayModifier.view") { attribute.wrappedValue.overlay },
                alignment: graph.rule(name: "OverlayModifier.alignment") { attribute.wrappedValue.alignment },
                inputs: inputs
            )
            return .makeModifier(name: "OverlayModifier", modifier: modifier, inputs: inputs, body: body, draw: { _, _, list in
                DisplayList(items: list.items + (overlay.displayList?.wrappedValue.items ?? []))
            })
    }
}

extension View {

    /// Layers the views that you specify behind this view.
    ///
    /// The background is proposed the size of this view and placed by `alignment`; it does not change the layout.
    public func background<Background>(alignment: Alignment = .center, @ViewBuilder content: () -> Background) -> some View where Background : View {
        modifier(_BackgroundModifier(background: content(), alignment: alignment))
    }

    /// Sets the view's background to a style, filling the view's bounds.
    public func background<S>(_ style: S) -> some View where S : ShapeStyle {
        modifier(_BackgroundModifier(background: Rectangle().fill(style), alignment: .center))
    }

    /// Layers the views that you specify in front of this view.
    ///
    /// The overlay is proposed the size of this view and placed by `alignment`; it does not change the layout.
    public func overlay<Overlay>(alignment: Alignment = .center, @ViewBuilder content: () -> Overlay) -> some View where Overlay : View {
        modifier(_OverlayModifier(overlay: content(), alignment: alignment))
    }

    /// Layers a style over this view, filling its bounds.
    public func overlay<S>(_ style: S) -> some View where S : ShapeStyle {
        modifier(_OverlayModifier(overlay: Rectangle().fill(style), alignment: .center))
    }

    /// Adds a border to this view with the specified style and width, drawn inside the view's bounds.
    public func border<S>(_ content: S, width: Double = 1) -> some View where S : ShapeStyle {
        modifier(_OverlayModifier(overlay: Rectangle().strokeBorder(content, lineWidth: width), alignment: .center))
    }
}
