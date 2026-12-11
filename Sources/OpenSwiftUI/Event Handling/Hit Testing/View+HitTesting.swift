//
// View+HitTesting.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension HitTestNode {
    /// The node a handler modifier adds around `content`: it takes the region `contentShape` gave, or the frame.
    static func attaching(id: HitTestID, frame: Rect3D, content: HitTestNode?) -> HitTestNode {
        if let content, content.isShapeOverride {
            var node = content
            node.id = id
            node.isShapeOverride = false
            return node
        }
        return HitTestNode(id: id, frame: frame, children: content.map { [$0] } ?? [])
    }
}

/// Runs an action when the view is tapped.
@MainActor
public struct _TapGestureModifier: ViewModifier {
    public typealias Body = Never

    var count: Int
    var action: @MainActor () -> Void

    public static func _makeView(
        modifier: _GraphValue<_TapGestureModifier>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "TapGesture", modifier: modifier, inputs: inputs, body: body,
            hitTest: { modifier, drawing, content in
                var node = HitTestNode.attaching(id: drawing.id, frame: drawing.bounds, content: content)
                node.handlers.taps.append(.init(count: modifier.count, action: modifier.action))
                return node
            },
        )
    }
}

/// Runs an action when the pointer enters or leaves the view.
@MainActor
public struct _HoverModifier: ViewModifier {
    public typealias Body = Never

    var action: @MainActor (Bool) -> Void

    public static func _makeView(
        modifier: _GraphValue<_HoverModifier>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "Hover", modifier: modifier, inputs: inputs, body: body,
            hitTest: { modifier, drawing, content in
                var node = HitTestNode.attaching(id: drawing.id, frame: drawing.bounds, content: content)
                node.handlers.hover = modifier.action
                return node
            },
        )
    }
}

/// Enables or disables hit testing of the view and its subviews.
@MainActor
public struct _AllowsHitTestingModifier: ViewModifier {
    public typealias Body = Never

    var enabled: Bool

    public static func _makeView(
        modifier: _GraphValue<_AllowsHitTestingModifier>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "AllowsHitTesting", modifier: modifier, inputs: inputs, body: body,
            hitTest: { modifier, drawing, content in
                guard !modifier.enabled else { return content }
                guard let content else { return nil }
                var node = HitTestNode(
                    id: drawing.id, frame: drawing.bounds, shape: .none, children: [content],
                )
                node.allowsHitTesting = false
                return node
            },
        )
    }
}

/// Sets the region of the view that reacts to input, for the handlers that are added after it.
@MainActor
public struct _ContentShapeModifier<S: Shape>: ViewModifier {
    public typealias Body = Never

    var shape: S
    var eoFill: Bool

    public static func _makeView(
        modifier: _GraphValue<_ContentShapeModifier<S>>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "ContentShape", modifier: modifier, inputs: inputs, body: body,
            hitTest: { modifier, drawing, content in
                var node = HitTestNode(
                    id: drawing.id, frame: drawing.bounds,
                    shape: .path(modifier.shape.path(in: drawing.bounds), eoFill: modifier.eoFill),
                    children: content.map { [$0] } ?? [],
                )
                node.isShapeOverride = true
                return node
            },
        )
    }
}

public extension View {
    /// Runs `action` when the view is tapped once.
    func onTapGesture(perform action: @escaping @MainActor () -> Void) -> some View {
        modifier(_TapGestureModifier(count: 1, action: action))
    }

    /// Runs `action` when the view is tapped `count` times in a row.
    func onTapGesture(count: Int, perform action: @escaping @MainActor () -> Void) -> some View {
        modifier(_TapGestureModifier(count: max(count, 1), action: action))
    }

    /// Runs `action` with `true` when the pointer enters the view and with `false` when it leaves.
    func onHover(perform action: @escaping @MainActor (Bool) -> Void) -> some View {
        modifier(_HoverModifier(action: action))
    }

    /// Whether the view and its subviews take part in hit testing.
    func allowsHitTesting(_ enabled: Bool) -> some View {
        modifier(_AllowsHitTestingModifier(enabled: enabled))
    }

    /// Defines the region of the view that reacts to taps and hovers added after this modifier.
    func contentShape(_ shape: some Shape, eoFill: Bool = false) -> some View {
        modifier(_ContentShapeModifier(shape: shape, eoFill: eoFill))
    }
}
