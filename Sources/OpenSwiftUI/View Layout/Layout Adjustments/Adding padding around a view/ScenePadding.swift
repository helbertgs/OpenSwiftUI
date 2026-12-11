//
// ScenePadding.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The padding used to space a view from its containing scene.
///
/// Add scene padding to a view using the ``View/scenePadding(_:edges:)``
/// modifier.
public struct ScenePadding : Equatable, Sendable {

    let edges: EdgeInsets

    /// The minimum scene padding value.
    ///
    /// In Windows, this value represents the recommended spacing for the root
    /// view of a window.
    public static let minimum: ScenePadding = .init(edges: .init(.all, 10))

    /// The navigation bar content scene padding.
    public static let navigationBar: ScenePadding = .init(edges: .init(.all, 10))

    init(edges: EdgeInsets) {
        self.edges = edges
    }
}
