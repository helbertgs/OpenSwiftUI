//
// ToolbarItemAxisBehavior.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// Describes the bar axis behavior of a toolbar item.
///
/// Use this with the ``ToolbarContent/axisBehavior(_:)`` modifier to
/// control which bar axes a toolbar item can appear in.
public enum ToolbarItemAxisBehavior : Equatable, Hashable, Sendable {

    /// The automatic axis behavior.
    ///
    /// The system infers the supported axes based on the content type
    /// of the item. Image items support both axes; text and custom view
    /// items support only the horizontal axis.
    case automatic
}
