//
// ToolbarItem.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A model that represents an item which can be placed in the toolbar
/// or navigation bar.
public struct ToolbarItem<ID, Content> : ToolbarContent, ~Sendable where Content : View {

    /// The type of content representing the body of this toolbar content.
    public typealias Body = Never

    public var body: Never {
        fatalError("Not implemented yet")
    }
}

extension ToolbarItem where ID == () {

    /// Creates a toolbar item with the specified placement and content.
    ///
    /// - Parameters:
    ///   - placement: Which section of the toolbar
    ///     the item should be placed in.
    ///   - content: The content of the item.
    public init(placement: ToolbarItemPlacement = .automatic, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }
}

extension ToolbarItem : CustomizableToolbarContent where ID == String {

    /// Creates a toolbar item with the specified placement and content,
    /// which allows for user customization.
    ///
    /// - Parameters:
    ///   - id: A unique identifier for this item.
    ///   - placement: Which section of the toolbar
    ///     the item should be placed in.
    ///   - content: The content of the item.
    public init(id: String, placement: ToolbarItemPlacement = .automatic, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a toolbar item with the specified placement and content,
    /// which allows for user customization.
    ///
    /// - Parameters:
    ///   - id: A unique identifier for this item.
    ///   - placement: Which section of the toolbar
    ///     the item should be placed in.
    ///   - showsByDefault: Whether the item appears by default in the toolbar,
    ///     or only shows if the user explicitly adds it via customization.
    ///   - content: The content of the item.
    public init(id: String, placement: ToolbarItemPlacement = .automatic, showsByDefault: Bool, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }
}

extension ToolbarItem : @MainActor Identifiable where ID : Hashable {

    /// The stable identity of the entity associated with this instance.
    public var id: ID {
        fatalError("Not implemented yet")
    }
}
