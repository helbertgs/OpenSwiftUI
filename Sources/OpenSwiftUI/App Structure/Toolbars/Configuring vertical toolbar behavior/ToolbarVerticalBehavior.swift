//
// ToolbarVerticalBehavior.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A behavior that determines whether the vertical bar is used.
public enum ToolbarVerticalBehavior : Equatable, Hashable, Sendable {

    /// The system determines whether the vertical bar is rendered.
    case automatic

    /// The vertical bar is disabled.
    ///
    /// Bar content falls back to the standard horizontal top and bottom bars,
    /// and the vertical status bar reverts to the horizontal axis.
    case disabled
}
