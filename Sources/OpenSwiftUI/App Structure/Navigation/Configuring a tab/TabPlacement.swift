//
// TabPlacement.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A place that a tab can appear.
///
/// Not all `TabView` styles support all placements.
public enum TabPlacement : Equatable, Hashable, Sendable {

    /// The default tab location.
    case automatic

    /// The pinned tab placement location.
    case pinned

    /// The sidebar tab placement location.
    ///
    /// On visionOS in the ``TabViewStyle/sidebarAdaptable`` style, the
    /// ornament tab bar is considered part of the sidebar.
    case sidebarOnly
}
