//
// PaddingLayout.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A modifier that insets its content.
@frozen
public struct _PaddingLayout: ViewModifier {
    public typealias Body = Never

    public var insets: EdgeInsets

    @inlinable
    public init(insets: EdgeInsets) {
        self.insets = insets
    }

    /// The padding reduces the proposal by the insets and grows the reported size by them.
    ///
    /// Layout direction is not applied yet: `leading` is the left edge.
    public static func _makeView(
        modifier: _GraphValue<_PaddingLayout>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "PaddingLayout", modifier: modifier, inputs: inputs, body: body, layout: { $0.layout },
        )
    }

    private var horizontal: Double { insets.leading + insets.trailing }
    private var vertical: Double { insets.top + insets.bottom }

    private func proposalForContent(_ proposal: ProposedViewSize) -> ProposedViewSize {
        ProposedViewSize(
            width: proposal.width.map { max($0 - horizontal, 0) },
            height: proposal.height.map { max($0 - vertical, 0) },
        )
    }

    var layout: ModifierLayout {
        let modifier = self
        return ModifierLayout(
            sizeThatFits: { proposal, content in
                let size = content.sizeThatFits(modifier.proposalForContent(proposal))
                return Size3D(
                    width: size.width + modifier.horizontal, height: size.height + modifier.vertical,
                    depth: size.depth,
                )
            },
            place: { _, proposal, content in
                let forContent = modifier.proposalForContent(proposal)
                return ModifierPlacement(
                    origin: Point3D(x: modifier.insets.leading, y: modifier.insets.top, z: 0),
                    size: content.sizeThatFits(forContent),
                    proposal: forContent,
                )
            },
        )
    }
}

extension EdgeInsets {
    /// The insets of `edges`, each `length` points wide.
    init(_ edges: Edge.Set, _ length: Double) {
        self.init(
            top: edges.contains(.top) ? length : 0,
            leading: edges.contains(.leading) ? length : 0,
            bottom: edges.contains(.bottom) ? length : 0,
            trailing: edges.contains(.trailing) ? length : 0,
        )
    }
}

public extension View {
    /// Adds padding on the given edges. A `nil` length is the default padding, 16 points.
    ///
    /// - Parameters:
    ///   - edges: The edges to inset. The default is ``Edge/Set/all``.
    ///   - length: The amount to inset, or `nil` for the default.
    func padding(_ edges: Edge.Set = .all, _ length: Double? = nil) -> some View {
        modifier(_PaddingLayout(insets: EdgeInsets(edges, length ?? 16)))
    }

    /// Adds a different padding amount to each edge of this view.
    func padding(_ insets: EdgeInsets) -> some View {
        modifier(_PaddingLayout(insets: insets))
    }

    /// Adds an equal padding amount to all edges of this view.
    func padding(_ length: Double) -> some View {
        modifier(_PaddingLayout(insets: EdgeInsets(.all, length)))
    }
}
