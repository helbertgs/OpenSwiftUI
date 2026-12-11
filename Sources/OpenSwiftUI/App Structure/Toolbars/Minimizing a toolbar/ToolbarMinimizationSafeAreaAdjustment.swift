//
// ToolbarMinimizationSafeAreaAdjustment.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The safe area adjustment during toolbar minimization.
///
/// Use this type with the
/// ``View/toolbarMinimizationSafeAreaAdjustment(_:for:)`` modifier to
/// control whether the safe area updates as bars minimize. By default
/// the safe area adjusts interactively, but you can disable this to
/// keep content in place -- for example, when displaying full-bleed
/// media beneath a minimizing bar.
///
///     .toolbarMinimizationBehavior(
///         .onScrollDown, for: .navigationBar)
///     .toolbarMinimizationSafeAreaAdjustment(
///         .disabled, for: .navigationBar)
///
public enum ToolbarMinimizationSafeAreaAdjustment : Equatable, Hashable, Sendable {

    /// The system determines the safe area adjustment.
    case automatic
}
