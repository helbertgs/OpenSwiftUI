//
// ToolbarMinimizationRestoration.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The restoration behavior during toolbar minimization.
///
/// Use this type with the ``View/toolbarMinimizationRestoration(_:for:)``
/// modifier to control when a minimized toolbar restores. By default the
/// toolbar restores when the user reverses scroll direction; with
/// ``atScrollEdge``, the toolbar instead restores only when the scroll
/// view's content reaches the scroll edge -- appropriate for screens
/// where the bar is mostly chrome that doesn't need to follow the user.
///
///     .toolbarMinimizationBehavior(
///         .onScrollDown, for: .navigationBar)
///     .toolbarMinimizationRestoration(
///         .atScrollEdge, for: .navigationBar)
///
public enum ToolbarMinimizationRestoration : Equatable, Hashable, Sendable {

    /// The system determines the restoration behavior.
    ///
    /// By default, the toolbar restores when the user reverses scroll
    /// direction.
    case automatic
}
