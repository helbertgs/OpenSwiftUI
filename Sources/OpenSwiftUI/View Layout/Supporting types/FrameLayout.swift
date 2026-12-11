//
// FrameLayout.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A modifier that gives its content a fixed size, in one or both dimensions.
@frozen
public struct _FrameLayout: ViewModifier {
    public typealias Body = Never

    public var width: Double?
    public var height: Double?
    public var alignment: Alignment

    @inlinable
    public init(width: Double?, height: Double?, alignment: Alignment) {
        self.width = width
        self.height = height
        self.alignment = alignment
    }

    /// The content gets the fixed dimensions, or the proposal where one is `nil`. The frame is the fixed size and
    /// the content is aligned inside it.
    public static func _makeView(
        modifier: _GraphValue<_FrameLayout>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "FrameLayout", modifier: modifier, inputs: inputs, body: body, layout: { $0.layout },
        )
    }

    func measure(_ proposal: ProposedViewSize, _ content: LayoutComputer) -> (
        proposal: ProposedViewSize, content: Size3D, frame: Size3D,
    ) {
        let forContent = ProposedViewSize(
            width: width ?? proposal.width, height: height ?? proposal.height,
        )
        let size = content.sizeThatFits(forContent)
        return (
            forContent, size,
            Size3D(width: width ?? size.width, height: height ?? size.height, depth: size.depth),
        )
    }

    var layout: ModifierLayout {
        let modifier = self
        return ModifierLayout(
            sizeThatFits: { proposal, content in modifier.measure(proposal, content).frame },
            place: { size, proposal, content in
                let measured = modifier.measure(proposal, content)
                return ModifierPlacement(
                    origin: modifier.alignment.origin(of: measured.content, in: size),
                    size: measured.content,
                    proposal: measured.proposal,
                )
            },
        )
    }
}

/// A modifier that clamps the size of its content between a minimum and a maximum.
@frozen
public struct _FlexFrameLayout: ViewModifier {
    public typealias Body = Never

    public var minWidth: Double?
    public var idealWidth: Double?
    public var maxWidth: Double?
    public var minHeight: Double?
    public var idealHeight: Double?
    public var maxHeight: Double?
    public var alignment: Alignment

    @inlinable
    public init(
        minWidth: Double?, idealWidth: Double?, maxWidth: Double?,
        minHeight: Double?, idealHeight: Double?, maxHeight: Double?,
        alignment: Alignment,
    ) {
        self.minWidth = minWidth
        self.idealWidth = idealWidth
        self.maxWidth = maxWidth
        self.minHeight = minHeight
        self.idealHeight = idealHeight
        self.maxHeight = maxHeight
        self.alignment = alignment
    }

    /// The proposal is clamped between min and max (an unspecified dimension becomes the ideal), the content
    /// measures itself in it, and the frame is the content's size clamped the same way. A `.infinity` maximum
    /// takes the whole (finite) proposal.
    public static func _makeView(
        modifier: _GraphValue<_FlexFrameLayout>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "FlexFrameLayout", modifier: modifier, inputs: inputs, body: body, layout: { $0.layout },
        )
    }

    /// One dimension: the proposal for the content, and the frame size once the content answered.
    private static func resolve(
        proposed: Double?, min: Double?, ideal: Double?, max: Double?,
    ) -> (forContent: Double?, frame: (Double) -> Double) {
        let low = min ?? -.infinity
        let high = max ?? .infinity
        func clamp(_ value: Double) -> Double { Swift.min(Swift.max(value, low), high) }

        let forContent: Double? = if let proposed, !proposed.isNaN {
            clamp(proposed)
        } else {
            ideal.map(clamp)
        }
        return (
            forContent,
            { content in
                if max != nil, high == .infinity, let forContent, forContent.isFinite {
                    // `maxWidth: .infinity`: the frame takes what it was offered, or more if the content needs it.
                    return clamp(Swift.max(forContent, content))
                }
                return clamp(content)
            },
        )
    }

    func measure(_ proposal: ProposedViewSize, _ content: LayoutComputer) -> (
        proposal: ProposedViewSize, content: Size3D, frame: Size3D,
    ) {
        let horizontal = Self.resolve(
            proposed: proposal.width, min: minWidth, ideal: idealWidth, max: maxWidth,
        )
        let vertical = Self.resolve(
            proposed: proposal.height, min: minHeight, ideal: idealHeight, max: maxHeight,
        )
        let forContent = ProposedViewSize(width: horizontal.forContent, height: vertical.forContent)
        let size = content.sizeThatFits(forContent)
        return (
            forContent,
            size,
            Size3D(
                width: horizontal.frame(size.width), height: vertical.frame(size.height), depth: size.depth,
            ),
        )
    }

    var layout: ModifierLayout {
        let modifier = self
        return ModifierLayout(
            sizeThatFits: { proposal, content in modifier.measure(proposal, content).frame },
            place: { size, proposal, content in
                let measured = modifier.measure(proposal, content)
                return ModifierPlacement(
                    origin: modifier.alignment.origin(of: measured.content, in: size),
                    size: measured.content,
                    proposal: measured.proposal,
                )
            },
        )
    }
}

extension Alignment {
    /// Where the top-leading corner of a child of size `child` goes so that it is aligned inside `container`.
    func origin(of child: Size3D, in container: Size3D) -> Point3D {
        Point3D(
            x: (container.width - child.width) * horizontal.fraction,
            y: (container.height - child.height) * vertical.fraction,
            z: 0,
        )
    }
}

public extension View {
    /// Positions this view within an invisible frame with the specified size.
    ///
    /// A `nil` dimension keeps the size the view proposes to its content. The view is aligned inside the frame
    /// by `alignment`.
    ///
    /// - Parameters:
    ///   - width: A fixed width for the resulting view, or `nil` to use the view's own width.
    ///   - height: A fixed height for the resulting view, or `nil` to use the view's own height.
    ///   - alignment: The alignment of this view inside the frame.
    func frame(width: Double? = nil, height: Double? = nil, alignment: Alignment = .center)
        -> some View
    {
        modifier(_FrameLayout(width: width, height: height, alignment: alignment))
    }

    /// Positions this view within an invisible frame having the specified minimum, ideal and maximum sizes.
    ///
    /// The proposal is clamped between the minimum and the maximum, and so is the size of the view. A maximum of
    /// `.infinity` makes the frame take all the space it is offered.
    func frame(
        minWidth: Double? = nil, idealWidth: Double? = nil, maxWidth: Double? = nil,
        minHeight: Double? = nil, idealHeight: Double? = nil, maxHeight: Double? = nil,
        alignment: Alignment = .center,
    ) -> some View {
        modifier(
            _FlexFrameLayout(
                minWidth: minWidth, idealWidth: idealWidth, maxWidth: maxWidth,
                minHeight: minHeight, idealHeight: idealHeight, maxHeight: maxHeight,
                alignment: alignment,
            ),
        )
    }
}
