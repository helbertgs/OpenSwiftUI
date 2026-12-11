//
// ToolbarContent.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// Conforming types represent items that can be placed in various locations
/// in a toolbar.
///
/// A type conforming to this protocol inherits `@preconcurrency @MainActor`
/// isolation from the protocol if the conformance is included in the type's
/// base declaration:
///
///     struct MyCustomType: Transition {
///         // `@preconcurrency @MainActor` isolation by default
///     }
///
/// Isolation to the main actor is the default, but it's not required. Declare
/// the conformance in an extension to opt out of main actor isolation:
///
///     extension MyCustomType: Transition {
///         // `nonisolated` by default
///     }
///
@MainActor
@preconcurrency
public protocol ToolbarContent {

    /// The type of content representing the body of this toolbar content.
    associatedtype Body : ToolbarContent

    /// The composition of content that comprise the toolbar content.
    @ContentBuilder @MainActor @preconcurrency var body: Self.Body { get }
}

extension ToolbarContent {

    /// Hides a toolbar item within its toolbar.
    ///
    /// Use this modifier to conditionally display a toolbar item in the
    /// toolbar.
    ///
    ///     struct ContentView {
    ///         @State private var showDownloads = false
    ///
    ///         var body: some View {
    ///             BrowserView()
    ///                 .toolbar {
    ///                     ToolbarItem {
    ///                         DownloadsButton()
    ///                     }
    ///                     .hidden(!showDownloads)
    ///                 }
    ///         }
    ///     }
    ///
    /// - Parameter hidden: Whether the toolbar item is hidden.
    public func hidden(_ hidden: Bool = true) -> some ToolbarContent {
        fatalError("Not implemented yet")
    }
}

extension ToolbarContent {

    /// Configures whether the content margins are removed.
    ///
    /// Use this modifier to remove the default padding around a toolbar item's
    /// content. This is useful for content that goes to the edge of the item.
    ///
    ///     .toolbar {
    ///         ToolbarItem {
    ///             CustomButton()
    ///         }
    ///         .contentMarginsRemoved()
    ///     }
    ///
    /// - Parameters:
    ///   - removed: Whether the content margins should be removed.
    public func contentMarginsRemoved(_ removed: Bool = true) -> some ToolbarContent {
        fatalError("Not implemented yet")
    }
}

extension ToolbarContent {

    /// Controls the visibility of the glass background effect on items
    /// in the toolbar. In certain contexts, such as the navigation bar
    /// on iOS and the window toolbar on macOS, toolbar items will be
    /// given a glass background effect that is shared with other items
    /// in the same logical grouping.
    ///
    /// This modifier adjusts the visibility of that effect. Hiding the
    /// effect will cause the item to be placed in its own grouping.
    ///
    ///     ContentView()
    ///         .toolbar {
    ///             ToolbarItem(placement: principal) {
    ///                 BuildStatus()
    ///             }
    ///             .sharedBackgroundVisibility(.hidden)
    ///         }
    ///
    /// - Parameter visibility: The visibility of the background effect.
    public func sharedBackgroundVisibility(_ visibility: Visibility) -> some ToolbarContent {
        fatalError("Not implemented yet")
    }
}

extension ToolbarContent {

    /// Defines the visibility priority for a toolbar item.
    ///
    /// When toolbar space is limited, items with a lower priority
    /// move into the overflow menu before items with a higher priority.
    /// The default is ``ToolbarItemVisibilityPriority/automatic``.
    ///
    /// For example, an important control can appear at the trailing edge
    /// of the toolbar, but still be shown as the window is made smaller:
    ///
    ///     struct RootView: View {
    ///         var body: some View {
    ///             ContentView()
    ///                 .toolbar {
    ///                     ToolbarItem {
    ///                         SecondaryControl()
    ///                     }
    ///                     ToolbarItem {
    ///                         PrimaryControl()
    ///                     }
    ///                     .visibilityPriority(.high)
    ///                 }
    ///         }
    ///     }
    ///
    /// - Parameter priority: The visibility priority for this toolbar
    ///   item.
    public func visibilityPriority(_ priority: ToolbarItemVisibilityPriority) -> some ToolbarContent {
        fatalError("Not implemented yet")
    }
}

extension ToolbarContent {

    /// The bar axis behavior of the toolbar item.
    ///
    /// Use this modifier to control which bar axes a toolbar item can
    /// appear in.
    ///
    /// The following example restricts an item to the horizontal axis.
    /// The item can only appear in a horizontal bar.
    ///
    ///     .toolbar {
    ///         ToolbarItem(placement: .primaryAction) {
    ///             Toggle(isOn: $isOn) { ... }
    ///         }
    ///         .axisBehavior(.horizontalOnly)
    ///     }
    ///
    /// If both horizontal & vertical bars are present and the item is
    /// `.verticalPreferred`, the system prefers placing the item in
    /// the vertical bar.
    ///
    /// - Parameter behavior: The axis behavior of the item.
    public func axisBehavior(_ behavior: ToolbarItemAxisBehavior) -> some ToolbarContent {
        fatalError("Not implemented yet")
    }
}

extension Never : ToolbarContent {
}
