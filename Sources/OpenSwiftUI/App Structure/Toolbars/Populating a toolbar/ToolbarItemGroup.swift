//
// ToolbarItemGroup.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A model that represents a group of `ToolbarItem`s which can be placed in
/// the toolbar or navigation bar.
public struct ToolbarItemGroup<Content> : ToolbarContent, ~Sendable where Content : View {

    /// Creates a toolbar item group with a specified placement and content.
    ///
    /// - Parameters:
    ///  - placement: Which section of the toolbar all of its vended
    ///    `ToolbarItem`s should be placed in.
    ///  - content: The content of the group. Each view specified in the
    ///    `ContentBuilder` will be given its own `ToolbarItem` in the toolbar.
    public init(placement: ToolbarItemPlacement = .automatic, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// The type of content representing the body of this toolbar content.
    public typealias Body = Never

    public var body: Never {
        fatalError("Not implemented yet")
    }
}

extension ToolbarItemGroup {

    /// Creates a toolbar item group with the specified placement, content,
    /// and a label describing that content.
    ///
    /// A toolbar item group provided a label wraps its content within a
    /// ``ControlGroup`` which allows the content to collapse down into a
    /// menu that presents its content based on available space.
    ///
    /// - Parameters:
    ///   - placement: Which section of the toolbar
    ///     the item should be placed in.
    ///   - content: The content of the item.
    ///   - label: The label describing the content of the item.
    public init<C, L>(placement: ToolbarItemPlacement = .automatic, @ContentBuilder content: () -> C, @ContentBuilder label: () -> L) where Content == LabeledToolbarItemGroupContent<C, L>, C : View, L : View {
        fatalError("Not implemented yet")
    }
}
