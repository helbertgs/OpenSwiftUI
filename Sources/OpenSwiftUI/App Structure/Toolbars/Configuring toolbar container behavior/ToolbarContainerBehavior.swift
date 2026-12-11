//
// ToolbarContainerBehavior.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// Whether a container acts as a toolbar container, reading the toolbar content of its child views and placing that content into its own bar.
///
/// For example, if your app has a split view where the detail column has multiple child NavigationStacks, set the toolbarContainerBehavior to .local on each stack so that each one renders its own toolbar, instead of their toolbar content being rendered in a single toolbar managed by the split view.
public enum ToolbarContainerBehavior : Equatable, Hashable, Sendable {

    /// The system decides whether this container renders the toolbar, or whether its toolbar content integrates into a parent container’s bar.
    case automatic

    /// This container reads the toolbar content of its child views and always renders the content as a distinct bar in this container.
    case local
}
