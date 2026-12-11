//
// ToolbarMinimizationBehavior.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The minimization behavior of a toolbar.
///
/// Use this type with the ``View/toolbarMinimizationBehavior(_:for:)``
/// modifier to control how toolbars minimize in response to scrolling.
///
/// On iOS, you can minimize the navigation bar using
/// ``onScrollDown`` or ``onScrollUp``:
///
///     NavigationStack {
///         ScrollView {
///             // ...
///         }
///         .toolbarMinimizationBehavior(
///             .onScrollDown, for: .navigationBar)
///     }
///
public enum ToolbarMinimizationBehavior : Equatable, Hashable, Sendable {

    /// The system determines the minimize behavior. By default,
    /// navigation bars on iOS will minimize when the view has a
    /// searchable using the ``SearchFieldPlacement/toolbarPrincipal``
    /// placement.
    case automatic
}
