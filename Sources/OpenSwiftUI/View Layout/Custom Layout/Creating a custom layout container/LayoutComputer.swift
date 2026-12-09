//
// LayoutComputer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 29, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// Answers how big a view wants to be for a proposal.
///
/// Every view of the minimal layout model (F9) outputs one. The parent proposes a size, reads the answer, then
/// writes the child's `position` and `size` attributes (see `_ViewInputs`).
struct LayoutComputer {

    /// The size the view takes for `proposal`. A `nil` dimension means "use your ideal size".
    var sizeThatFits: (ProposedViewSize) -> Size3D

    /// Creates a computer from a closure.
    init(_ closure: @escaping (ProposedViewSize) -> Size3D) {
        sizeThatFits = closure
    }

    /// A computer that always answers zero.
    init() {
        self.init(Size3D.zero)
    }

    /// Creates a computer that answers `size` for every proposal.
    init(_ size: Size3D) {
        self.init { _ in size }
    }

    /// A view that ignores the proposal.
    static func fixed(_ size: Size3D) -> LayoutComputer {
        LayoutComputer(size)
    }

    /// A view that takes the proposal, and uses `ideal` for the dimensions that are `nil`.
    ///
    /// An infinite proposal is answered with infinity: that is how a container measures how flexible a child is.
    static func flexible(ideal: Size3D) -> LayoutComputer {
        LayoutComputer { proposal in
            Size3D(
                width: Self.resolve(proposal.width, ideal: ideal.width),
                height: Self.resolve(proposal.height, ideal: ideal.height),
                depth: ideal.depth
            )
        }
    }

    static func resolve(_ proposed: Double?, ideal: Double) -> Double {
        guard let proposed, !proposed.isNaN else { return ideal }
        return max(proposed, 0)
    }
}
