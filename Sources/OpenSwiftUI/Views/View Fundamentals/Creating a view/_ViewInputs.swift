//
// _ViewInputs.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jun 26, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// The context passed into each `_makeView`.
///
/// In the real AttributeGraph this carries only layout and environment inputs —
/// never the graph itself. The graph is accessed implicitly via
/// `_GraphContext.current` inside any `rule {}` or `input()` invoked during `_makeView`.
@MainActor
public struct _ViewInputs {
    var base: _GraphInputs
    var environment: Attribute<EnvironmentValues> {
        get { base.environment }
        set { base.environment = newValue }
    }

    var isEnabled: Attribute<Bool> {
        base.isEnabled
    }

    var needsDynamicLayout: Bool {
        get { base.needsDynamicLayout }
        set { base.needsDynamicLayout = newValue }
    }

    var needsGeometry: Bool = true
    var needsLayout: Bool = true
    /// The view's origin in root coordinates (the root is at the top-left of the window). Written by the parent.
    var position: Attribute<Point3D>
    /// The size the parent gave the view, which is its own `sizeThatFits(proposal)`. Written by the parent.
    var size: Attribute<Size3D>
    /// The proposal the parent made to the view. Written by the parent, so that a container places its children
    /// with the same proposal it measured them with.
    var proposal: Attribute<ProposedViewSize>
    var transaction: Attribute<Transaction> {
        get { base.transaction }
        set { base.transaction = newValue }
    }

    init(
        base: _GraphInputs,
        position: Attribute<Point3D>,
        size: Attribute<Size3D>,
        proposal: Attribute<ProposedViewSize>? = nil,
    ) {
        self.base = base
        self.position = position
        self.size = size
        self.proposal =
            proposal ?? size.graph.rule(name: "proposal") { ProposedViewSize(size.wrappedValue) }
    }

    /// The graph the inputs belong to. Rules that run later cannot rely on `_GraphContext.current`, so
    /// `_makeView` implementations take the graph from here.
    var graph: Graph { size.graph }

    /// Inputs for the root of a graph: `position` is `.zero` and `size` is `size`, both plain input attributes.
    static func makeRoot(base: _GraphInputs, size: Size3D) -> _ViewInputs {
        let graph = base.environment.graph
        return _ViewInputs(
            base: base,
            position: graph.input(name: "position", Point3D.zero),
            size: graph.input(name: "size", size),
        )
    }
}
