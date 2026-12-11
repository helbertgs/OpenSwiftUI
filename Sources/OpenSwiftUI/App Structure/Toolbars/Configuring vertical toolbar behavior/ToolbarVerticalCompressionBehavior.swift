//
// ToolbarVerticalCompressionBehavior.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// How bars compress when different types of toolbars are placed together
/// and space is constrained.
///
/// Use this with the `View.toolbarVerticalCompressionBehavior(_:)` modifier to
/// control which items compress first when space is limited.
public enum ToolbarVerticalCompressionBehavior : Equatable, Hashable, Sendable {

    /// The automatic compression behavior.
    ///
    /// On iOS, this behavior prefers the tab bar.
    case automatic
}
