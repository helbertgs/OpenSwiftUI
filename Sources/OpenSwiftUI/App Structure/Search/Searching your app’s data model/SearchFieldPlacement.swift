//
// SearchFieldPlacement.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The placement of a search field in a view hierarchy.
///
/// You can give a preferred placement to any of the searchable modifiers, like
/// ``View/searchable(text:placement:prompt:)``:
///
///     var body: some View {
///         NavigationView {
///             PrimaryView()
///             SecondaryView()
///             Text("Select a primary and secondary item")
///         }
///         .searchable(text: $text, placement: .sidebar)
///     }
///
/// Depending on the containing view hierachy, SwiftUI might not be able to
/// fulfill your request.
public enum SearchFieldPlacement : Equatable, Hashable, Sendable {

    /// SwiftUI places the search field automatically.
    ///
    /// Placement of the search field depends on the platform:
    /// * In iOS, iPadOS, and macOS, the search field appears in the toolbar.
    /// * In tvOS and watchOS, the search field appears inline with its
    ///   content.
    case automatic

    /// The search field appears in the toolbar.
    ///
    /// The precise placement depends on the platform:
    /// * In iOS and watchOS, the search field appears below the
    ///   navigation bar and is revealed by scrolling.
    /// * In iPadOS, the search field appears in the trailing
    ///   navigation bar.
    /// * In macOS, the search field appears in the trailing toolbar.
    case toolbar

    /// The search field appears in the principal section of the toolbar.
    ///
    /// See `ToolbarItemPlacement.principal` for more information.
    case toolbarPrincipal

    /// The search field appears in the sidebar of a navigation view.
    ///
    /// The precise placement depends on the platform:
    /// * In iOS and iPadOS the search field appears in the section of
    ///   the navigation bar associated with the sidebar.
    /// * In macOS the search field appears as a sticky header in the sidebar,
    /// attached to the toolbar.
    ///
    /// If a sidebar isn't available, like when you apply the searchable
    /// modifier to a view other than a navigation split view, SwiftUI uses
    /// automatic placement instead.
    ///
    /// - Note: The search field appears inline with
    /// the sidebar's content when building with the Xcode 16 SDKs or earlier.
    case sidebar
}
