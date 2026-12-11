//
// WindowLayoutRoot.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 4, 2025.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A proxy which represents the root contents of a window.
///
/// This type acts like a proxy for the contents of the window defined by a OpenSwiftUI Scene.
/// The ``Scene.defaultWindowPlacement(_:)`` modifier receives an instance of this type, representing the contents of the window being created.
///
/// Use this proxy to get information about the window’s contents, like it’s size.
@MainActor
public struct WindowLayoutRoot {
    // MARK: - Property(ies).

    /// The graph of the window's content. `nil` for a root that measures nothing.
    let viewGraph: ViewGraph?

    // MARK: - Constructor(s).

    init(viewGraph: ViewGraph? = nil) {
        self.viewGraph = viewGraph
    }

    // MARK: - Instance Methods

    /// Asks the window’s content for its size.
    ///
    /// - Parameter proposal: A proposed size for the subview. In OpenSwiftUI, views choose their own size, but can take a size proposal from their parent view into account when doing so.
    /// - Returns: The size that the content chooses for itself, given the proposal from its container view.
    public func sizeThatFits(_ proposal: ProposedViewSize) -> Size3D {
        viewGraph?.sizeThatFits(proposal: proposal) ?? .zero
    }
}
