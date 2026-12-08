//
// DisplayList.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

/// A tree of drawing operations that a renderer replays.
///
/// A `GraphicsContext` records into a display list; a backend (software or OpenGL) walks it.
struct DisplayList : Equatable, Sendable {

    /// The items, in drawing order (first is drawn first).
    public var items: [Item]

    /// Creates a list with the given items.
    public init(items: [Item] = []) {
        self.items = items
    }
}
