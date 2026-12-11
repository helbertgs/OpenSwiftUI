//
// ToolbarRole.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 4, 2025.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The purpose of content that populates the toolbar.
///
/// A toolbar role provides a description of the purpose of content that
/// populates the toolbar. The purpose of the content influences how a toolbar
/// renders its content. For example, a ``ToolbarRole/browser`` will
/// automatically leading align the title of a toolbar in iPadOS.
///
/// Provide this type to the ``View/toolbarRole(_:)`` modifier:
///
///     ContentView()
///         .navigationTitle("Browser")
///         .toolbarRole(.browser)
///         .toolbar {
///             ToolbarItem(placement: .primaryAction) {
///                 AddButton()
///             }
///          }
///
public enum ToolbarRole : Equatable, Hashable, Sendable {

    /// The automatic role.
    ///
    /// In iOS, tvOS, and watchOS this resolves to the
    /// ``ToolbarRole/navigationStack`` role. In macOS, this resolves to the
    /// ``ToolbarRole/editor`` role.
    case automatic

    /// The editor role.
    ///
    /// Use this role for a toolbar that primarily displays controls
    /// geared towards editing document-like content. In iPadOS, this will
    /// leading align the navigation title, allow for toolbar items to occupy
    /// the center of the navigation bar, and provide a custom appearance
    /// for any back button present in the toolbar.
    case editor
}
