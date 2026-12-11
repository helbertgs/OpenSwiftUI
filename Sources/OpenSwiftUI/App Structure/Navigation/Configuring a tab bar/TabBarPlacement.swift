//
// TabBarPlacement.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A placement for tabs in a tab view.
public enum TabBarPlacement : Equatable, Hashable, Sendable {

    /// Top bar of a tab view.
    ///
    /// A tab bar can display as the top
    /// bar in ``TabViewStyle/tabBarOnly`` on iPad and macOS, or
    /// ``TabViewStyle/sidebarAdaptable`` on iPad.
    case topBar

    /// The sidebar of a tab view.
    ///
    /// A tab bar can appear as a sidebar
    /// in ``TabViewStyle/sidebarAdaptable`` on iPad,
    /// macOS, visionOS, and tvOS.
    case sidebar

    /// Bottom bar of a tab view.
    case bottomBar

    /// Tab view displaying as an ornament.
    case ornament

    /// Tab view displaying as an indicator
    /// that shows the position within
    /// the pages.
    case pageIndicator
}
