//
// ContainerLayout.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// How a container arranges its children (the minimal layout model of F9).
struct ContainerArrangement: Equatable {
    enum Kind: Equatable {
        /// `HStack`: children side by side, aligned vertically.
        case horizontal(VerticalAlignment)
        /// `VStack`: children one under another, aligned horizontally.
        case vertical(HorizontalAlignment)
        /// `ZStack`: children on top of each other.
        case layered(Alignment)
    }

    var kind: Kind

    /// The space between neighbours. `nil` is `ContainerArrangement.defaultSpacing`. Ignored by `.layered`.
    var spacing: Double?

    static let defaultSpacing = 8.0

    /// What a view outside any stack does with several children: it behaves like a `VStack` with the default
    /// alignment and spacing.
    static let implicitStack = ContainerArrangement(kind: .vertical(.center), spacing: nil)
}

/// Where a container puts one child, relative to the container's origin.
struct ChildPlacement: Equatable {
    var origin: Point3D
    var size: Size3D
    /// The proposal the container made to the child.
    var proposal: ProposedViewSize
}

/// The propose, size, place algorithm of the stacks.
///
/// Both questions the layout engine asks (how big is the container for a proposal, and where does each child go)
/// run the same code, so the size a parent reads is the size the container then lays its children out in.
enum ContainerLayout {
    struct Result: Equatable {
        var size: Size3D
        var placements: [ChildPlacement]
    }

    static func layout(
        _ arrangement: ContainerArrangement, children: [LayoutComputer], proposal: ProposedViewSize,
    ) -> Result {
        switch arrangement.kind {
        case let .horizontal(alignment):
            stack(
                axis: .horizontal, crossFraction: alignment.fraction, spacing: arrangement.spacing,
                children: children, proposal: proposal,
            )
        case let .vertical(alignment):
            stack(
                axis: .vertical, crossFraction: alignment.fraction, spacing: arrangement.spacing,
                children: children, proposal: proposal,
            )
        case let .layered(alignment):
            layered(alignment, children: children, proposal: proposal)
        }
    }

    // MARK: - Stacks

    private enum Axis {
        case horizontal, vertical

        func main(_ size: Size3D) -> Double { self == .horizontal ? size.width : size.height }
        func cross(_ size: Size3D) -> Double { self == .horizontal ? size.height : size.width }
        func main(_ proposal: ProposedViewSize) -> Double? {
            self == .horizontal ? proposal.width : proposal.height
        }

        func cross(_ proposal: ProposedViewSize) -> Double? {
            self == .horizontal ? proposal.height : proposal.width
        }

        func proposal(main: Double?, cross: Double?) -> ProposedViewSize {
            self == .horizontal
                ? ProposedViewSize(width: main, height: cross)
                : ProposedViewSize(width: cross, height: main)
        }

        func point(main: Double, cross: Double) -> Point3D {
            self == .horizontal ? Point3D(x: main, y: cross, z: 0) : Point3D(x: cross, y: main, z: 0)
        }

        func size(main: Double, cross: Double) -> Size3D {
            self == .horizontal
                ? Size3D(width: main, height: cross, depth: 0)
                : Size3D(width: cross, height: main, depth: 0)
        }
    }

    /// Children are offered space least flexible first, each getting an equal share of what is left.
    ///
    /// A child's flexibility is how much its main size can change: the size for an infinite proposal minus the
    /// size for a zero one. Each cross-axis proposal is the container's own.
    private static func stack(
        axis: Axis, crossFraction: Double, spacing: Double?, children: [LayoutComputer],
        proposal: ProposedViewSize,
    ) -> Result {
        guard !children.isEmpty else {
            return Result(size: .zero, placements: [])
        }
        let gap = spacing ?? ContainerArrangement.defaultSpacing
        let totalGap = gap * Double(children.count - 1)
        let crossProposal = axis.cross(proposal)

        var sizes = [Size3D](repeating: .zero, count: children.count)
        var proposals = [ProposedViewSize](repeating: .unspecified, count: children.count)

        if let available = axis.main(proposal), available.isFinite {
            let flexibility = children.map { child -> Double in
                let low = axis.main(child.sizeThatFits(axis.proposal(main: 0, cross: crossProposal)))
                let high = axis.main(
                    child.sizeThatFits(axis.proposal(main: .infinity, cross: crossProposal)),
                )
                return high - low
            }
            let order = children.indices.sorted { (flexibility[$0], $0) < (flexibility[$1], $1) }
            var remaining = max(available - totalGap, 0)
            for (position, index) in order.enumerated() {
                let share = remaining / Double(children.count - position)
                let offered = axis.proposal(main: share, cross: crossProposal)
                let size = children[index].sizeThatFits(offered)
                proposals[index] = offered
                sizes[index] = size
                remaining = max(remaining - axis.main(size), 0)
            }
        } else {
            // No finite space to share: every child takes the size it asks for.
            for index in children.indices {
                let offered = axis.proposal(main: axis.main(proposal), cross: crossProposal)
                proposals[index] = offered
                sizes[index] = children[index].sizeThatFits(offered)
            }
        }

        let crossSize = sizes.map { axis.cross($0) }.max() ?? 0
        var cursor = 0.0
        var placements: [ChildPlacement] = []
        for (index, size) in sizes.enumerated() {
            let cross = (crossSize - axis.cross(size)) * crossFraction
            placements.append(
                ChildPlacement(
                    origin: axis.point(main: cursor, cross: cross), size: size, proposal: proposals[index],
                ),
            )
            cursor += axis.main(size) + gap
        }
        let mainSize = sizes.map { axis.main($0) }.reduce(0, +) + totalGap
        return Result(size: axis.size(main: mainSize, cross: crossSize), placements: placements)
    }

    // MARK: - Layers

    /// Every child is proposed the container's proposal; the container is as big as its biggest child in each
    /// dimension, and each child sits at the alignment inside it.
    private static func layered(
        _ alignment: Alignment, children: [LayoutComputer], proposal: ProposedViewSize,
    ) -> Result {
        let sizes = children.map { $0.sizeThatFits(proposal) }
        let width = sizes.map(\.width).max() ?? 0
        let height = sizes.map(\.height).max() ?? 0
        let placements = sizes.map { size in
            ChildPlacement(
                origin: Point3D(
                    x: (width - size.width) * alignment.horizontal.fraction,
                    y: (height - size.height) * alignment.vertical.fraction,
                    z: 0,
                ),
                size: size,
                proposal: proposal,
            )
        }
        return Result(size: Size3D(width: width, height: height, depth: 0), placements: placements)
    }
}

// MARK: - Alignment guides

extension HorizontalAlignment {
    /// Where the guide sits across the width of a view: 0 at the leading edge, 1 at the trailing one.
    /// Custom guides are treated as `center`; layout direction is not applied yet.
    var fraction: Double {
        switch self {
        case .leading: 0
        case .trailing: 1
        default: 0.5
        }
    }
}

extension VerticalAlignment {
    /// Where the guide sits down the height of a view: 0 at the top, 1 at the bottom.
    /// Baselines are approximated by the top (first) and the bottom (last); custom guides are treated as `center`.
    var fraction: Double {
        switch self {
        case .top, .firstTextBaseline: 0
        case .bottom, .lastTextBaseline: 1
        default: 0.5
        }
    }
}
