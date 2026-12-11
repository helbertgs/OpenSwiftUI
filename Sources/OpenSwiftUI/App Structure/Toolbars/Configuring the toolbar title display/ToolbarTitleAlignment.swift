//
// ToolbarTitleAlignment.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A preferred alignment for a navigation bar's title.
///
/// Use values of this type with the ``View/toolbarTitleAlignment(_:)``
/// modifier to override the title alignment the system would use.
///
///     NavigationStack {
///         ContentView()
///             .navigationTitle("Library")
///             .toolbarTitleAlignment(.center)
///     }
///
/// To read the alignment the system actually used, see
/// ``EnvironmentValues/toolbarTitleAlignment``.
public enum ToolbarTitleAlignment : Equatable, Hashable, Sendable {

    /// The system determines the alignment.
    ///
    /// The system chooses an alignment based on the context the title is
    /// rendered in.
    ///
    /// When read from ``EnvironmentValues/toolbarTitleAlignment``, this means
    /// the system has not resolved an alignment for the title.
    case automatic

    /// The title is leading-aligned.
    case leading

    /// The title is center-aligned.
    ///
    /// Unlike ``ToolbarTitleAlignment/automatic``, this never falls back to
    /// the default alignment.
    case center
}
