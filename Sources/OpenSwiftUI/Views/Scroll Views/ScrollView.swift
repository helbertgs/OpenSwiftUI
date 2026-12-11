//
// ScrollView.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// The state of a scroll view's scrolling.
///
/// The window system this framework runs on (GLFW 3.4) reports a wheel notch as `(dx, dy)` with no phase and no inertia, so
/// only ``idle`` and ``interacting`` ever happen here: ``interacting`` on the first wheel event and ``idle`` when
/// 0.15 seconds pass without one. ``tracking``, ``decelerating`` and ``animating`` exist for source compatibility and never occur.
public enum ScrollPhase: Equatable, Sendable {
    /// Not scrolling.
    case idle
    /// A touch is down but has not moved. Never happens here.
    case tracking
    /// The wheel is turning.
    case interacting
    /// Inertia after the pointer let go. Never happens here.
    case decelerating
    /// A programmatic scroll. Never happens here.
    case animating
}

/// What a scroll view knows about its content after layout, so the wheel can stop at the limit.
@MainActor
final class ScrollMetrics {
    var contentLength = 0.0
    var viewportLength = 0.0

    var maxOffset: Double { max(contentLength - viewportLength, 0) }
}

/// Lays its content out without a limit along one axis, clips it to the bounds and moves it by the scroll offset.
@MainActor
public struct _ScrollModifier: ViewModifier {
    public typealias Body = Never

    var axis: Axis
    var offset: Binding<Double>
    var metrics: ScrollMetrics

    func proposal(_ proposal: ProposedViewSize, viewport: Size3D? = nil) -> ProposedViewSize {
        switch axis {
        case .vertical: ProposedViewSize(width: viewport?.width ?? proposal.width, height: nil)
        case .horizontal: ProposedViewSize(width: nil, height: viewport?.height ?? proposal.height)
        }
    }

    func layout() -> ModifierLayout {
        let modifier = self
        return ModifierLayout(
            sizeThatFits: { proposal, content in
                let size = content.sizeThatFits(modifier.proposal(proposal))
                return Size3D(width: proposal.width ?? size.width, height: proposal.height ?? size.height, depth: size.depth)
            },
            place: { size, proposal, content in
                let inner = modifier.proposal(proposal, viewport: size)
                let contentSize = content.sizeThatFits(inner)
                let length = modifier.axis == .vertical ? contentSize.height : contentSize.width
                modifier.metrics.contentLength = length
                modifier.metrics.viewportLength = modifier.axis == .vertical ? size.height : size.width
                let shift = min(max(modifier.offset.wrappedValue, 0), modifier.metrics.maxOffset)
                let origin = modifier.axis == .vertical ? Point3D(x: 0, y: -shift, z: 0) : Point3D(x: -shift, y: 0, z: 0)
                return ModifierPlacement(origin: origin, size: contentSize, proposal: inner)
            },
        )
    }

    /// Scrolls by the wheel travel; `false` when the offset is at the limit the wheel pushes toward.
    func scrollBy(dx: Double, dy: Double) -> Bool {
        let delta = axis == .vertical ? -dy : dx
        guard delta != 0 else { return false }
        let current = min(max(offset.wrappedValue, 0), metrics.maxOffset)
        let next = min(max(current + delta, 0), metrics.maxOffset)
        guard next != current else { return false }
        offset.wrappedValue = next
        return true
    }

    public static func _makeView(
        modifier: _GraphValue<_ScrollModifier>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "Scroll", modifier: modifier, inputs: inputs, body: body,
            layout: { $0.layout() },
            draw: { _, drawing, list in
                .wrapping(
                    list, in: .clip(Path(drawing.bounds), FillStyle(), []),
                    frame: { GraphicsContext.intersection($0, drawing.bounds) },
                )
            },
            hitTest: { modifier, drawing, content in
                var node = HitTestNode(id: drawing.id, frame: drawing.bounds, children: content.map { [$0] } ?? [])
                node.clipsToFrame = true
                node.handlers.scroll = ScrollHandler { dx, dy in modifier.scrollBy(dx: dx, dy: dy) }
                return node
            },
        )
    }
}

/// A view whose content scrolls along one axis with the mouse wheel.
///
/// Only one axis scrolls: `.horizontal` when that is the only axis given, `.vertical` otherwise. The wheel goes to the deepest scroll view
/// under the pointer that can still move that way; at its limit the event goes to the one around it. There is no inertia.
@MainActor
public struct ScrollView<Content: View>: View {
    public var axes: Axis.Set
    public var content: Content

    @State private var offset = 0.0
    @State private var metrics = ScrollMetrics()

    public init(_ axes: Axis.Set = .vertical, @ViewBuilder content: () -> Content) {
        self.axes = axes
        self.content = content()
    }

    public var body: some View {
        content.modifier(_ScrollModifier(axis: axes == .horizontal ? .horizontal : .vertical, offset: $offset, metrics: metrics))
    }
}

/// Runs an action when the scrolling of a scroll view under the view starts or stops.
@MainActor
public struct _ScrollPhaseModifier: ViewModifier {
    public typealias Body = Never

    var action: @MainActor (ScrollPhase, ScrollPhase) -> Void

    public static func _makeView(
        modifier: _GraphValue<_ScrollPhaseModifier>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "ScrollPhase", modifier: modifier, inputs: inputs, body: body,
            hitTest: { modifier, drawing, content in
                var node = HitTestNode.attaching(id: drawing.id, frame: drawing.bounds, content: content)
                node.handlers.scrollPhase = modifier.action
                return node
            },
        )
    }
}

public extension View {
    /// Runs `action` with the old and the new phase when the scrolling of a scroll view the view is on or contains changes phase.
    func onScrollPhaseChange(_ action: @escaping @MainActor (ScrollPhase, ScrollPhase) -> Void) -> some View {
        modifier(_ScrollPhaseModifier(action: action))
    }
}
