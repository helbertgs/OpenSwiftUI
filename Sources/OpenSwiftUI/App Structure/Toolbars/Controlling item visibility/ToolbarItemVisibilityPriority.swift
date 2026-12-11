//
// ToolbarItemVisibilityPriority.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A value that defines the visibility priority of a toolbar item.
///
/// When a toolbar runs out of space, it moves items into an overflow
/// menu. Visibility priority controls the order in which that happens:
/// items with a lower priority move first, keeping higher-priority
/// items visible longer as the window shrinks.
///
/// Use values of this type with the
/// ``ToolbarContent/visibilityPriority(_:)`` modifier. For example,
/// to keep a share button visible longer than an archive button:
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
public struct ToolbarItemVisibilityPriority : Equatable, Hashable, Sendable {

    let rawValue: Int

    /// The default priority that lets the system determine the item's
    /// visibility in the toolbar.
    public static var automatic: ToolbarItemVisibilityPriority {
        .init(rawValue: 0)
    }

    /// A priority that moves the item to the overflow menu before
    /// items with the default or high priority.
    ///
    /// Use for secondary actions, such as archive or delete, that
    /// don't need persistent visibility in the toolbar.
    public static var low: ToolbarItemVisibilityPriority {
        .init(rawValue: 1)
    }

    /// A priority that keeps the item in the toolbar longer than
    /// items with the default or low priority.
    ///
    /// Use for frequently used actions that need to stay visible as
    /// the toolbar shrinks.
    public static var high: ToolbarItemVisibilityPriority {
        .init(rawValue: 2)
    }

    /// Creates a priority lower than the specified value.
    ///
    /// The priority is lower than `other` but doesn't cross below
    /// the next lower system priority. For example,
    /// `ToolbarItemVisibilityPriority(lowerThan: .high)` returns a value
    /// that is less than `.high` but greater than `.automatic`.
    ///
    /// Priorities created with the same base value are equal:
    ///
    ///     let x = ToolbarItemVisibilityPriority(lowerThan: .high)
    ///     let y = ToolbarItemVisibilityPriority(lowerThan: .high)
    ///     x == y // true
    ///
    public init(lowerThan other: ToolbarItemVisibilityPriority) {
        fatalError("Not implemented yet")
    }

    /// Creates a priority higher than the specified value.
    ///
    /// The priority is higher than `other` but doesn't cross above
    /// the next higher system priority. For example,
    /// `ToolbarItemVisibilityPriority(higherThan: .high)` returns a
    /// value that is greater than `.high`.
    ///
    /// Priorities created with the same base value are equal:
    ///
    ///     let x = ToolbarItemVisibilityPriority(higherThan: .high)
    ///     let y = ToolbarItemVisibilityPriority(higherThan: .high)
    ///     x == y // true
    ///
    public init(higherThan other: ToolbarItemVisibilityPriority) {
        fatalError("Not implemented yet")
    }

    init(rawValue: Int) {
        self.rawValue = rawValue
    }
}

extension ToolbarItemVisibilityPriority : Comparable {

    /// Returns a Boolean value indicating whether the value of the first
    /// argument is less than that of the second argument.
    ///
    /// This function is the only requirement of the `Comparable` protocol. The
    /// remainder of the relational operator functions are implemented by the
    /// standard library for any type that conforms to `Comparable`.
    ///
    /// - Parameters:
    ///   - lhs: A value to compare.
    ///   - rhs: Another value to compare.
    public static func < (lhs: ToolbarItemVisibilityPriority, rhs: ToolbarItemVisibilityPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
