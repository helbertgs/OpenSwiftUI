//
// ToolbarDefaultItemKind.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A kind of toolbar item a `View` adds by default.
///
/// `View`s can add toolbar items clients may wish to remove or customize. A
/// default item kind can be passed to the ``View/toolbar(removing:)`` modifier
/// to remove the item. Documentation on the `View` placing the default item
/// should reference the `ToolbarDefaultItemKind` used to remove the item.
public enum ToolbarDefaultItemKind : Equatable, Hashable, Sendable {

    /// The sidebar toggle toolbar item a `NavigationSplitView` adds by default.
    case sidebarToggle

    case title

    case search
}
