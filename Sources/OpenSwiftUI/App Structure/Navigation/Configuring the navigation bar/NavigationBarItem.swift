//
// NavigationPath.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A configuration for a navigation bar that represents a view at the top of a navigation stack.
///
/// Use one of the ``NavigationBarItem.TitleDisplayMode`` values to configure a navigation bar title’s display mode with the ``navigationBarTitleDisplayMode(_:)`` view modifier.
public struct NavigationBarItem : Sendable, SendableMetatype {

    /// A style for displaying the title of a navigation bar.
    ///
    /// Use one of these values with the ``navigationBarTitleDisplayMode(_:)`` view modifier to configure the title of a navigation bar.
    public enum TitleDisplayMode : Equatable, Hashable, Sendable, SendableMetatype {

        /// Inherit the display mode from the previous navigation item.
        case automatic

        /// Display the title within the standard bounds of the navigation bar.
        case inline

        /// Display a large title within an expanded navigation bar.
        case large
    }
}
