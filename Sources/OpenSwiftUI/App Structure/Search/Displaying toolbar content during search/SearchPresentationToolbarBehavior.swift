//
// SearchPresentationToolbarBehavior.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A type that defines how the toolbar behaves when presenting search.
///
/// Use this type in combination with the
/// ``View/searchPresentationToolbarBehavior(_:)``
public enum SearchPresentationToolbarBehavior : Equatable, Hashable, Sendable {

    /// The automatic behavior.
    case automatic

    /// The avoid hiding content behavior.
    ///
    /// In iOS, this will avoid hiding content in the toolbar as
    /// it adapts to a search presentation. This has no effect on other
    /// platforms.
    case avoidHidingContent
}
