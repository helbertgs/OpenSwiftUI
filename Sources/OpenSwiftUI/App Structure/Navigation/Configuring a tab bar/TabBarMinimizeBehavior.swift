//
// TabBarMinimizeBehavior.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation


// A behavior that determines when a tab bar minimizes.
///
/// A minimized tab bar becomes smaller so that the content behind it has more
/// room. Pass a value of this type to the
/// ``View/tabBarMinimizeBehavior(_:)`` modifier to specify the behavior.
///
/// The following example minimizes the tab bar as soon as someone scrolls down
/// through a feed, and restores it when they scroll back up:
///
///     TabView {
///         Tab("Feed", systemImage: "list.bullet") {
///             FeedView()
///         }
///
///         Tab("Profile", systemImage: "person") {
///             ProfileView()
///         }
///     }
///     .tabBarMinimizeBehavior(.onScrollDown)
public enum TabBarMinimizeBehavior : Equatable, Hashable, Sendable {

    /// Determine the behavior automatically based on the surrounding context.
    ///
    /// The depends on the platform:
    /// * On iOS, iPadOS, tvOS, and watchOS, the tab bar does not minimize.
    /// * On visionOS, the tab bar minimizes when people look away from it.
    /// * On macOS, the tab bar minimizes when the window has reduced space.
    case automatic
}
