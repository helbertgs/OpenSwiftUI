//
// ContentMarginGuide.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A guide for resolving the content margins for a view.
///
/// Apply a guide to a view with the
/// ``View/contentMargins(for:edges:alignment:)`` modifier, or read its
/// value from a ``GeometryProxy``. SwiftUI provides
/// ``ContentMarginGuide/container``.
public struct ContentMarginGuide : Equatable, Hashable, Sendable {
    let edges: EdgeInsets

    init(edges: EdgeInsets) {
        self.edges = edges
    }
}

extension ContentMarginGuide {

    /// The margins of the container the view is in.
    ///
    /// These margins are the default spacing to use when laying out
    /// content in a view. The value depends on the platform, the size of
    /// the container, and the position of the view within it.
    ///
    /// This guide vends the system layout margins, which range from 16 to 20
    /// points on iPhone and are larger on platforms like tvOS. On iPhone Duo,
    /// the margin can also be asymmetric, applying different values on each
    /// side of the device when next to a vertical bar. Apply or read the guide
    /// instead of writing these values into your layout.
    public static var container: ContentMarginGuide {
        .init(edges: .init(.all, 16))
    }
}
