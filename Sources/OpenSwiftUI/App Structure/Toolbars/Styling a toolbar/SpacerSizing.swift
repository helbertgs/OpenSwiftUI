//
// SpacerSizing.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 4, 2025.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A type which defines how spacers should size themselves.
///
/// Use this type in coordination with the ``ToolbarSpacer`` type to define
/// if the spacer should be a flexible size, or a fixed size using
/// system-defined sizing rules.
///
/// For example, the following adds a fixed-size toolbar spacer between the
/// share and more buttons in the toolbar:
///
///     ContentView()
///         .toolbar(id: "main-toolbar") {
///             ToolbarItem(id: "tag") {
///                TagButton()
///             }
///             ToolbarItem(id: "share") {
///                ShareButton()
///             }
///             ToolbarSpacer(.fixed)
///             ToolbarItem(id: "more") {
///                MoreButton()
///             }
///         }
public enum SpacerSizing : Equatable, Hashable, Sendable {

    /// The flexible spacer sizing behavior. The spacer will expand to
    /// accommodate as much space as it is given in the current context.
    case flexible

    /// The fixed spacer sizing behavior. The spacer will use a pre-defined
    /// size determined by the system and the context in which the spacer is
    /// used.
    case fixed
}
