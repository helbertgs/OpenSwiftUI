//
// Tab.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The content for a tab and the tab's associated tab item in a tab view.
public struct Tab<Value, Content, Label> : Sendable {
}

extension Tab : TabContent where Value : Hashable, Content : View, Label : View {

    /// The type used to drive selection for the containing tab view.
    public typealias TabValue = Value

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init<S>(_ title: S, image: String, value: Value, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel, S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<S>(_ title: S, image: String, value: Value, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel, S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init<S, T>(_ title: S, image: String, value: T, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, S : StringProtocol, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<S, T>(_ title: S, image: String, value: T, role: TabRole?, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, S : StringProtocol, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init(_ titleKey: LocalizedStringKey, image: String, value: Value, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a localized string resource.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init(_ titleResource: LocalizedStringResource, image: String, value: Value, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init(_ titleKey: LocalizedStringKey, image: String, value: Value, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init(_ titleResource: LocalizedStringResource, image: String, value: Value, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init<T>(_ titleKey: LocalizedStringKey, image: String, value: T, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init<T>(_ titleResource: LocalizedStringResource, image: String, value: T, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<T>(_ titleKey: LocalizedStringKey, image: String, value: T, role: TabRole?, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value, with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - image: The image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<T>(_ titleResource: LocalizedStringResource, image: String, value: T, role: TabRole?, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init<S>(_ title: S, systemImage: String, value: Value, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel, S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<S>(_ title: S, systemImage: String, value: Value, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel, S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init<S, T>(_ title: S, systemImage: String, value: T, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, S : StringProtocol, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<S, T>(_ title: S, systemImage: String, value: T, role: TabRole?, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, S : StringProtocol, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init(_ titleKey: LocalizedStringKey, systemImage: String, value: Value, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init(_ titleResource: LocalizedStringResource, systemImage: String, value: Value, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init(_ titleKey: LocalizedStringKey, systemImage: String, value: Value, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init(_ titleResource: LocalizedStringResource, systemImage: String, value: Value, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init<T>(_ titleKey: LocalizedStringKey, systemImage: String, value: T, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init<T>(_ titleResource: LocalizedStringResource, systemImage: String, value: T, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a localized string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<T>(_ titleKey: LocalizedStringKey, systemImage: String, value: T, role: TabRole?, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a tab that the tab view presents when the tab view's selection
    /// matches the tab's value using a system image for the tab's tab item image,
    /// with a localized string resource.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - systemImage: The system image for the tab's tab item.
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<T>(_ titleResource: LocalizedStringResource, systemImage: String, value: T, role: TabRole?, @ContentBuilder content: () -> Content) where Value == T?, Label == DefaultTabLabel, T : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view, with an empty label.
    ///
    /// - Parameters:
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init(value: Value, @ContentBuilder content: () -> Content) where Label == EmptyView {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view, with an empty label.
    ///
    /// - Parameters:
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    public init<V>(value: V, @ContentBuilder content: () -> Content) where Value == V?, Label == EmptyView, V : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab with a label inferred from the role.
    ///
    /// - Parameters:
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The `role` defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init(value: Value, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab with a label inferred from the role.
    ///
    /// - Parameters:
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The `role` defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<V>(value: V, role: TabRole?, @ContentBuilder content: () -> Content) where Value == V?, Label == DefaultTabLabel, V : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab with a label that you can use in a tab view.
    ///
    /// - Parameters:
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    ///     - label: The label for the tab's tab item.
    public init(value: Value, @ContentBuilder content: () -> Content, @ContentBuilder label: () -> Label) {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab with a label that you can use in a tab view.
    ///
    /// - Parameters:
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    ///     - label: The label for the tab's tab item.
    public init(value: Value, role: TabRole?, @ContentBuilder content: () -> Content, @ContentBuilder label: () -> Label) {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab with a label that you can use in a tab view.
    ///
    /// - Parameters:
    ///     - value: The `selection` value which selects this tab.
    ///     - content: The view content of the tab.
    ///     - label: The label for the tab's tab item.
    public init<V>(value: V, @ContentBuilder content: () -> Content, @ContentBuilder label: () -> Label) where Value == V?, V : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab with a label that you can use in a tab view.
    ///
    /// - Parameters:
    ///     - value: The `selection` value which selects this tab.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    ///     - label: The label for the tab's tab item.
    public init<V>(value: V, role: TabRole?, @ContentBuilder content: () -> Content, @ContentBuilder label: () -> Label) where Value == V?, V : Hashable {
        fatalError("Not implemented yet")
    }

    /// The value of this type's nested content.
    public var body: Tab<Value, Content, Label> {
        return self
    }

    /// The type of content representing the body of this content type.
    public typealias Body = Tab<Value, Content, Label>
}

extension Tab where Value == Never, Content : View, Label : View {

    /// Creates a new tab that you can use in a tab view, with a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - content: The view content of the tab.
    public init<S>(_ title: S, image: String, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel, S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view, with a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<S>(_ title: S, image: String, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel, S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view, with a localized
    /// string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - content: The view content of the tab.
    public init(_ titleKey: LocalizedStringKey, image: String, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view, with a localized
    /// string resource.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - image: The image for the tab's tab item.
    ///     - content: The view content of the tab.
    public init(_ titleResource: LocalizedStringResource, image: String, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view, with a localized
    /// string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - image: The image for the tab's tab item.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init(_ titleKey: LocalizedStringKey, image: String, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view, with a localized
    /// string resource.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - image: The image for the tab's tab item.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init(_ titleResource: LocalizedStringResource, image: String, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view using a system image
    /// for the tab item's image, and a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - systemImage: The image for the tab's tab item.
    ///     - content: The view content of the tab.
    public init<S>(_ title: S, systemImage: String, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel, S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view using a system image
    /// for the tab item's image, and a string label.
    ///
    /// - Parameters:
    ///     - title: The label for the tab's tab item.
    ///     - systemImage: The image for the tab's tab item.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init<S>(_ title: S, systemImage: String, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel, S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view using a system image
    /// for the tab item's image, and a localized string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - systemImage: The image for the tab's tab item.
    ///     - content: The view content of the tab.
    public init(_ titleKey: LocalizedStringKey, systemImage: String, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view using a system image
    /// for the tab item's image, and a localized string key label.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - systemImage: The image for the tab's tab item.
    ///     - content: The view content of the tab.
    public init(_ titleResource: LocalizedStringResource, systemImage: String, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view using a system image
    /// for the tab item's image, and a localized string key label.
    ///
    /// - Parameters:
    ///     - titleKey: The localized string key label for the tab's tab item.
    ///     - systemImage: The image for the tab's tab item.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init(_ titleKey: LocalizedStringKey, systemImage: String, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view using a system image
    /// for the tab item's image, and a localized string key label.
    ///
    /// - Parameters:
    ///     - titleResource: The localized string resource label for the tab's
    ///       tab item.
    ///     - systemImage: The image for the tab's tab item.
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init(_ titleResource: LocalizedStringResource, systemImage: String, role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }
}

extension Tab where Value == Never, Content : View, Label : View {

    /// Creates a new tab that you can use in a tab view, with an empty label.
    ///
    /// - Parameters:
    ///     - content: The view content of the tab.
    public init(@ContentBuilder content: () -> Content) where Label == EmptyView {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab that you can use in a tab view, with an empty label.
    ///
    /// - Parameters:
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    public init(role: TabRole?, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab with a label that you can use in a tab view.
    ///
    /// - Parameters:
    ///     - content: The view content of the tab.
    ///     - label: The label for the tab's tab item.
    public init(@ContentBuilder content: () -> Content, @ContentBuilder label: () -> Label) {
        fatalError("Not implemented yet")
    }

    /// Creates a new tab with a label that you can use in a tab view.
    ///
    /// - Parameters:
    ///     - role: The role defining the semantic purpose of the tab.
    ///     - content: The view content of the tab.
    ///     - label: The label for the tab's tab item.
    public init(role: TabRole?, @ContentBuilder content: () -> Content, @ContentBuilder label: () -> Label) {
        fatalError("Not implemented yet")
    }
}
