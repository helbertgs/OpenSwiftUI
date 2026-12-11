//
// ToolbarSpacer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A standard space item in toolbars.
///
/// A space item creates visual breaks in the toolbar between items. Spacers
/// can have a standard fixed size or be flexible and push items apart.
///
/// Spacers can also be used in customizable toolbars:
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
///
/// Space items are customizable and can be added, removed, and rearranged by
/// users. If a customizable toolbar supports a spacer of a given type, users
/// can also add in multiple copies of that spacer from the customization
/// panel.
public struct ToolbarSpacer : ToolbarContent, CustomizableToolbarContent, ~Sendable {

    /// Creates a toolbar spacer item with the specified sizing behavior
    /// and placement.
    public init(_ sizing: SpacerSizing = .flexible, placement: ToolbarItemPlacement = .automatic) {
        fatalError("Not implemented yet")
    }

    public typealias Body = Never

    public var body: Never {
        fatalError("Not implemented yet")
    }
}
