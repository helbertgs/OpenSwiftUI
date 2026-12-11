//
// ToolbarPlacement.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The placement of a toolbar.
///
/// Use this type in conjunction with modifiers like
/// ``View/toolbarBackground(_:for:)`` and ``View/toolbarVisibility(_:for:)`` to
/// customize the appearance of different bars managed by SwiftUI. Not all bars
/// support all types of customizations.
///
/// See ``ToolbarItemPlacement`` to learn about the different regions of these
/// toolbars that you can place your own controls into.
public enum ToolbarPlacement : Equatable, Hashable, Sendable {

    /// The primary toolbar.
    ///
    /// Depending on the context, this may refer to the navigation bar of an
    /// app on iOS, or watchOS, the tab bar of an app on tvOS, or the window
    /// toolbar / window titlebar of an app on macOS.
    case automatic

    /// The placement for the containing window's toolbar, sometimes referred to
    /// as the titlebar.
    ///
    /// When hidden using ``View/toolbarVisibility(_:for:)``, this hides the entire
    /// window toolbar, including the title and "traffic light" window controls.
    /// To remove the custom toolbar item content only, use
    /// ``ToolbarPlacement/automatic``.
    ///
    /// Use ``View/toolbarBackground(_:for:)`` to hide the background
    /// of the window toolbar.
    case windowToolbar

    /// Creates a unique accessory bar placement.
    ///
    /// On macOS, accessory bars are in a section below the title bar and
    /// toolbar area of the window. Each separate identifier will correspond to
    /// a separate accessory bar that is added to this area.
    ///
    /// Use a custom placement to control the appearance of the containing bar
    /// for items using a custom ``ToolbarItemPlacement`` with the same
    /// identifier.
    ///
    ///     private let favoritesBarID = "com.example.favoritesBar"
    ///     extension ToolbarItemPlacement {
    ///         static let favoritesBar = accessoryBar(id: favoritesBarID)
    ///     }
    ///     extension ToolbarPlacement {
    ///         static let favoritesBar = accessoryBar(id: favoritesBarID)
    ///     }
    ///     ...
    ///     BrowserView()
    ///         .toolbar {
    ///             ToolbarItem(placement: .favoritesBar) {
    ///                 FavoritesBar()
    ///             }
    ///         }
    ///         .toolbar(.hidden, for: .favoritesBar)
    ///
    /// - Parameter id: A unique identifier for this placement.
    public static func accessoryBar<ID>(id: ID) -> ToolbarPlacement where ID : Hashable {
        fatalError("Not implemented yet")
    }
}

extension ToolbarPlacement {

    /// Creates a custom accessory bar placement.
    ///
    /// ``ToolbarPlacement/accessoryBar(_:)`` should be used instead.
    public init<ID>(id: ID) where ID : Hashable {
        fatalError("Not implemented yet")
    }
}
