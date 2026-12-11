//
// ToolbarTitleMenu.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The title menu of a toolbar.
///
/// A title menu represents common functionality that can be done on the
/// content represented by your app's toolbar or navigation title. This
/// menu may be populated from your app's commands like
/// ``CommandGroupPlacement/saveItem`` or
/// ``CommandGroupPlacement/printItem``.
///
///     ContentView()
///         .toolbar {
///             ToolbarTitleMenu()
///         }
///
/// You can provide your own set of actions to override this behavior.
///
///     ContentView()
///         .toolbar {
///             ToolbarTitleMenu {
///                 DuplicateButton()
///                 PrintButton()
///             }
///         }
///
/// In iOS and iPadOS, this will construct a menu that can be presented by
/// tapping the navigation title in the app's navigation bar.
public struct ToolbarTitleMenu<Content> : ToolbarContent, CustomizableToolbarContent, ~Sendable where Content : View {

    /// Creates a toolbar title menu where actions are inferred from your
    /// apps commands.
    public init() where Content == EmptyView {
        fatalError("Not implemented yet")
    }

    /// Creates a toolbar title menu.
    ///
    /// - Parameter content: The content of the toolbar title menu.
    public init(@ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// The type of content representing the body of this toolbar content.
    public typealias Body = Never

    public var body: Never {
        fatalError("Not implemented yet")
    }
}
