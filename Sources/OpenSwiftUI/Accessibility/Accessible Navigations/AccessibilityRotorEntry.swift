//
// AccessibilityRotorEntry.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Sep 19, 2024.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A struct representing an entry in an Accessibility Rotor.
public struct AccessibilityRotorEntry<ID: Hashable> {
    // MARK: - Creating a rotor entry

    /// Create a Rotor entry with a specific label and range. This Rotor entry will be associated with the Accessibility element that owns the Rotor.
    /// - Parameters:
    ///   - label: Optional localized string used to show this Rotor entry to users. If no label is specified, the Rotor entry will be labeled based on the text at that range.
    ///   - textRange: Optional range of text associated with this Rotor entry. This should be a range within text that is set as the either label or accessibility value of the associated element.
    ///   - prepare: Optional closure to run before a Rotor entry is navigated to, to prepare the UI as needed. This can be used to bring the UI element or text on-screen if it isn’t already, and OpenSwiftUI not able to automatically scroll to it.
    public init(
        _: Text? = nil, textRange _: Range<String.Index>, prepare _: @escaping (() -> Void) = {},
    ) where ID == Never {}

    /// Create a Rotor entry with a specific label and range. This Rotor entry will be associated with the Accessibility element that owns the Rotor.
    /// - Parameters:
    ///   - label: Optional localized string used to show this Rotor entry to users. If no label is specified, the Rotor entry will be labeled based on the text at that range.
    ///   - textRange: Optional range of text associated with this Rotor entry. This should be a range within text that is set as the either label or accessibility value of the associated element.
    ///   - prepare: Optional closure to run before a Rotor entry is navigated to, to prepare the UI as needed. This can be used to bring the UI element or text on-screen if it isn’t already, and OpenSwiftUI not able to automatically scroll to it.
    public init(
        _: LocalizedStringKey, textRange _: Range<String.Index>,
        prepare _: @escaping (() -> Void) = {},
    ) {}

    /// Create a Rotor entry with a specific label and range. This Rotor entry will be associated with the Accessibility element that owns the Rotor.
    /// - Parameters:
    ///   - label: Optional localized string used to show this Rotor entry to users. If no label is specified, the Rotor entry will be labeled based on the text at that range.
    ///   - textRange: Optional range of text associated with this Rotor entry. This should be a range within text that is set as the either label or accessibility value of the associated element.
    ///   - prepare: Optional closure to run before a Rotor entry is navigated to, to prepare the UI as needed. This can be used to bring the UI element or text on-screen if it isn’t already, and OpenSwiftUI not able to automatically scroll to it.
    public init(_: some StringProtocol, textRange _: Range<String.Index>, prepare _: @escaping (() -> Void) = {})
        where ID == Never {}

    /// Create a Rotor entry with a specific label and identifier, with an optional range.
    /// - Parameters:
    ///   - labelKey: Localized string used to show this Rotor entry to users.
    ///   - id: Used to find the UI element associated with this Rotor entry. This identifier should be used within a scrollView, either in a ForEach or using an id call.
    ///   - textRange: Optional range of text associated with this Rotor entry. This should be a range within text that is set as the either label or accessibility value of the associated element.
    ///   - prepare: Optional closure to run before a Rotor entry is navigated to, to prepare the UI as needed. This can be used to bring the UI element on-screen if it isn’t already, and OpenSwiftUI is not able to automatically scroll to it.
    public init(
        _: Text, id _: ID, textRange _: Range<String.Index>? = nil,
        prepare _: @escaping (() -> Void) = {},
    ) {}

    /// Create a Rotor entry with a specific label and identifier, with an optional range.
    /// - Parameters:
    ///   - labelKey: Localized string used to show this Rotor entry to users.
    ///   - id: Used to find the UI element associated with this Rotor entry. This identifier should be used within a scrollView, either in a ForEach or using an id call.
    ///   - textRange: Optional range of text associated with this Rotor entry. This should be a range within text that is set as the either label or accessibility value of the associated element.
    ///   - prepare: Optional closure to run before a Rotor entry is navigated to, to prepare the UI as needed. This can be used to bring the UI element on-screen if it isn’t already, and OpenSwiftUI is not able to automatically scroll to it.
    public init(
        _: LocalizedStringKey, id _: ID, textRange _: Range<String.Index>? = nil,
        prepare _: @escaping (() -> Void) = {},
    ) {}

    /// Create a Rotor entry with a specific label and identifier, with an optional range.
    /// - Parameters:
    ///   - labelKey: Localized string used to show this Rotor entry to users.
    ///   - id: Used to find the UI element associated with this Rotor entry. This identifier should be used within a scrollView, either in a ForEach or using an id call.
    ///   - textRange: Optional range of text associated with this Rotor entry. This should be a range within text that is set as the either label or accessibility value of the associated element.
    ///   - prepare: Optional closure to run before a Rotor entry is navigated to, to prepare the UI as needed. This can be used to bring the UI element on-screen if it isn’t already, and OpenSwiftUI is not able to automatically scroll to it.
    public init(
        _: some StringProtocol, id _: ID, textRange _: Range<String.Index>? = nil, prepare _: @escaping (() -> Void) = {},
    ) {}

    // MARK: - Creating an identified rotor entry in a namespace

    /// Create a Rotor entry with a specific label, identifier and namespace, and with an optional range.
    /// - Parameters:
    ///   - label: Localized string used to show this Rotor entry to users.
    ///   - id: Used to find the UI element associated with this Rotor entry. This identifier and namespace should match a call to accessibilityRotorEntry(id:in).
    ///   - namespace: Namespace for this identifier. Should match a call to accessibilityRotorEntry(id:in).
    ///   - textRange: Optional range of text associated with this Rotor entry. This should be a range within text that is set as the accessibility label or accessibility value of the associated element.
    ///   - prepare: Optional closure to run before a Rotor entry is navigated to, to prepare the UI as needed. This should be used to bring the Accessibility element on-screen, if scrolling is needed to get to it.
    public init(
        _: Text, id _: ID, in _: Namespace.ID, textRange _: Range<String.Index>? = nil,
        prepare _: @escaping (() -> Void) = {},
    ) {}

    /// Create a Rotor entry with a specific label, identifier and namespace, and with an optional range.
    /// - Parameters:
    ///   - label: Localized string used to show this Rotor entry to users.
    ///   - id: Used to find the UI element associated with this Rotor entry. This identifier and namespace should match a call to accessibilityRotorEntry(id:in).
    ///   - namespace: Namespace for this identifier. Should match a call to accessibilityRotorEntry(id:in).
    ///   - textRange: Optional range of text associated with this Rotor entry. This should be a range within text that is set as the accessibility label or accessibility value of the associated element.
    ///   - prepare: Optional closure to run before a Rotor entry is navigated to, to prepare the UI as needed. This should be used to bring the Accessibility element on-screen, if scrolling is needed to get to it.
    public init(
        _: LocalizedStringKey, id _: ID, in _: Namespace.ID,
        textRange _: Range<String.Index>? = nil, prepare _: @escaping (() -> Void) = {},
    ) {}

    /// Create a Rotor entry with a specific label, identifier and namespace, and with an optional range.
    /// - Parameters:
    ///   - label: Localized string used to show this Rotor entry to users.
    ///   - id: Used to find the UI element associated with this Rotor entry. This identifier and namespace should match a call to accessibilityRotorEntry(id:in).
    ///   - namespace: Namespace for this identifier. Should match a call to accessibilityRotorEntry(id:in).
    ///   - textRange: Optional range of text associated with this Rotor entry. This should be a range within text that is set as the accessibility label or accessibility value of the associated element.
    ///   - prepare: Optional closure to run before a Rotor entry is navigated to, to prepare the UI as needed. This should be used to bring the Accessibility element on-screen, if scrolling is needed to get to it.
    public init(
        _: some StringProtocol, _: ID, in _: Namespace.ID, textRange _: Range<String.Index>? = nil,
        prepare _: @escaping (() -> Void) = {},
    ) {}
}
