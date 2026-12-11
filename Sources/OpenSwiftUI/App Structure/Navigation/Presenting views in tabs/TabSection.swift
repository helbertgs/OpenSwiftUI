//
// TabSection.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A container that you can use to add hierarchy within a tab view.
///
/// Use ``TabSection`` to organize tab content into separate sections. Each section
/// has custom tab content that you provide on a per-instance basis. You can also
/// provide a header for each section.
public struct TabSection<Header, Content, Footer, SelectionValue> : Sendable {
}

extension TabSection : TabContent where Header : View, Content : TabContent, Footer : View, SelectionValue == Content.TabValue {
    public var body: TabSection<Header, Content, Footer, SelectionValue> {
        return self
    }

    /// The type used to drive selection for the containing tab view.
    public typealias TabValue = Content.TabValue

    /// The type of content representing the body of this content type.
    public typealias Body = TabSection<Header, Content, Footer, SelectionValue>
}

extension TabSection where Content : TabContent, SelectionValue : Hashable {

    /// Creates a section with a header and the provided section content.
    ///
    /// - Parameters:
    ///   - content: The section's content.
    ///   - header: A view to use as the section's header.
    public init(@TabContentBuilder<SelectionValue> content: () -> Content, @ContentBuilder header: () -> Header) where Header : View, Footer == EmptyView {
        fatalError("Not implemented yet")
    }

    /// Creates a section with the provided section content.
    /// - Parameters:
    ///   - content: The section's content.
    public init(@TabContentBuilder<SelectionValue> content: () -> Content) where Header == EmptyView, Footer == EmptyView {
        fatalError("Not implemented yet")
    }

    /// Creates a section with the provided content.
    /// - Parameters:
    ///   - title: The label for the section's header.
    ///   - content: The section's content.
    public init<S>(_ title: S, @TabContentBuilder<SelectionValue> content: () -> Content) where Header == Text, Footer == EmptyView, S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a section with the provided content.
    /// - Parameters:
    ///   - titleKey: The localized string key label for the section's header.
    ///   - content: The section's content.
    public init(_ titleKey: LocalizedStringKey, @TabContentBuilder<SelectionValue> content: () -> Content) where Header == Text, Footer == EmptyView {
        fatalError("Not implemented yet")
    }

    /// Creates a section with the provided content.
    /// - Parameters:
    ///   - titleResource: The localized string resource label for the section's
    ///     header.
    ///   - content: The section's content.
    public init(_ titleResource: LocalizedStringResource, @TabContentBuilder<SelectionValue> content: () -> Content) where Header == Text, Footer == EmptyView {
        fatalError("Not implemented yet")
    }

    /// Creates a section with a header and the provided section content.
    ///
    /// This initializer overload allows for non optional tab content to be
    /// passed into `content`, even if the selection value of the tab
    /// view is optional.
    ///
    /// - Parameters:
    ///   - content: The section's content.
    ///   - header: A view to use as the section's header.
    public init<V>(@TabContentBuilder<V?> content: () -> Content, @ContentBuilder header: () -> Header) where Header : View, Footer == EmptyView, SelectionValue == V?, V : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a section with the provided section content.
    ///
    /// This initializer overload allows for non optional tab content to be
    /// passed into `content`, even if the selection value of the tab
    /// view is optional.
    ///
    /// - Parameters:
    ///   - content: The section's content.
    public init<V>(@TabContentBuilder<V?> content: () -> Content) where Header == EmptyView, Footer == EmptyView, SelectionValue == V?, V : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a section with the provided content.
    ///
    /// This initializer overload allows for non optional tab content to be
    /// passed into `content`, even if the selection value of the tab
    /// view is optional.
    ///
    /// - Parameters:
    ///   - title: The label for the section's header.
    ///   - content: The section's content.
    public init<V, S>(_ title: S, @TabContentBuilder<V?> content: () -> Content) where Header == Text, Footer == EmptyView, SelectionValue == V?, V : Hashable, S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a section with the provided content.
    ///
    /// This initializer overload allows for non optional tab content to be
    /// passed into `content`, even if the selection value of the tab
    /// view is optional.
    ///
    /// - Parameters:
    ///   - titleKey: The localized string key label for the section's header.
    ///   - content: The section's content.
    public init<V>(_ titleKey: LocalizedStringKey, @TabContentBuilder<V?> content: () -> Content) where Header == Text, Footer == EmptyView, SelectionValue == V?, V : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a section with the provided content.
    ///
    /// This initializer overload allows for non optional tab content to be
    /// passed into `content`, even if the selection value of the tab
    /// view is optional.
    ///
    /// - Parameters:
    ///   - titleResource: The localized string resource label for the section's
    ///     header.
    ///   - content: The section's content.
    public init<V>(_ titleResource: LocalizedStringResource, @TabContentBuilder<V?> content: () -> Content) where Header == Text, Footer == EmptyView, SelectionValue == V?, V : Hashable {
        fatalError("Not implemented yet")
    }
}
