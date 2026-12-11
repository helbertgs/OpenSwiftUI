//
// View+AcessibleNavigations.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Sep 19, 2024.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

public extension View {
    // MARK: - Working with rotors

    /// Create an Accessibility Rotor with the specified user-visible label, and entries generated from the content closure.
    /// - Parameters:
    ///   - label: Localized label identifying this Rotor to the user.
    ///   - entries: Content used to generate Rotor entries. This can include AccessibilityRotorEntry structs, as well as constructs such as if and ForEach.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor(
        _: Text, @AccessibilityRotorContentBuilder entries _: @escaping () -> some AccessibilityRotorContent,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label, and entries generated from the content closure.
    /// - Parameters:
    ///   - label: Localized label identifying this Rotor to the user.
    ///   - entries: Content used to generate Rotor entries. This can include AccessibilityRotorEntry structs, as well as constructs such as if and ForEach.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor(
        _: LocalizedStringKey,
        @AccessibilityRotorContentBuilder entries _: @escaping () -> some AccessibilityRotorContent,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label, and entries generated from the content closure.
    /// - Parameters:
    ///   - label: Localized label identifying this Rotor to the user.
    ///   - entries: Content used to generate Rotor entries. This can include AccessibilityRotorEntry structs, as well as constructs such as if and ForEach.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor(
        _: AccessibilitySystemRotor,
        @AccessibilityRotorContentBuilder entries _: @escaping () -> some AccessibilityRotorContent,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label, and entries generated from the content closure.
    /// - Parameters:
    ///   - label: Localized label identifying this Rotor to the user.
    ///   - entries: Content used to generate Rotor entries. This can include AccessibilityRotorEntry structs, as well as constructs such as if and ForEach.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor(
        _: some StringProtocol, @AccessibilityRotorContentBuilder entries _: @escaping () -> some AccessibilityRotorContent,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries.
    /// - Parameters:
    ///   - rotorLabel: Localized label identifying this Rotor to the user.
    ///   - entries: An array of values that will be used to generate the entries of the Rotor.
    ///   - entryID: Key path on the entry type that can be used to generate an identifier for the Entry. The identifiers must match up with identifiers in ForEach or explicit id calls within the ScrollView.
    ///   - entryLabel: Key path on the entry type that can be used to get a user-visible label for every Rotor entry. This is used on Windows when the user opens the list of entries for the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor<EntryModel>(
        _: Text, entries _: [EntryModel], entryID _: KeyPath<EntryModel, some Hashable>,
        entryLabel _: KeyPath<EntryModel, String>,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries.
    /// - Parameters:
    ///   - rotorLabel: Localized label identifying this Rotor to the user.
    ///   - entries: An array of values that will be used to generate the entries of the Rotor.
    ///   - entryID: Key path on the entry type that can be used to generate an identifier for the Entry. The identifiers must match up with identifiers in ForEach or explicit id calls within the ScrollView.
    ///   - entryLabel: Key path on the entry type that can be used to get a user-visible label for every Rotor entry. This is used on Windows when the user opens the list of entries for the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor<EntryModel>(
        _: LocalizedStringKey, entries _: [EntryModel], entryID _: KeyPath<EntryModel, some Hashable>,
        entryLabel _: KeyPath<EntryModel, String>,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries.
    /// - Parameters:
    ///   - rotorLabel: Localized label identifying this Rotor to the user.
    ///   - entries: An array of values that will be used to generate the entries of the Rotor.
    ///   - entryID: Key path on the entry type that can be used to generate an identifier for the Entry. The identifiers must match up with identifiers in ForEach or explicit id calls within the ScrollView.
    ///   - entryLabel: Key path on the entry type that can be used to get a user-visible label for every Rotor entry. This is used on Windows when the user opens the list of entries for the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor<EntryModel>(
        _: AccessibilitySystemRotor, entries _: [EntryModel],
        entryID _: KeyPath<EntryModel, some Hashable>, entryLabel _: KeyPath<EntryModel, String>,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries.
    /// - Parameters:
    ///   - rotorLabel: Localized label identifying this Rotor to the user.
    ///   - entries: An array of values that will be used to generate the entries of the Rotor.
    ///   - entryID: Key path on the entry type that can be used to generate an identifier for the Entry. The identifiers must match up with identifiers in ForEach or explicit id calls within the ScrollView.
    ///   - entryLabel: Key path on the entry type that can be used to get a user-visible label for every Rotor entry. This is used on Windows when the user opens the list of entries for the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor<EntryModel>(
        _: some StringProtocol, entries _: [EntryModel], entryID _: KeyPath<EntryModel, some Hashable>,
        entryLabel _: KeyPath<EntryModel, String>,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries.
    /// - Parameters:
    ///   - rotorLabel: Localized label identifying this Rotor to the user.
    ///   - entries: An array of identifiable values that will be used to generate the entries of the Rotor. The identifiers of the Identifiable values must match up with identifiers in a ForEach or explicit id calls within the ScrollView. When the user navigates to entries from this Rotor, OpenSwiftUI will automatically scroll them into place as needed.
    ///   - entryLabel: Key path on the Identifiable type that can be used to get a user-visible label for every Rotor entry. This is used on Windows when the user opens the list of entries for the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor<EntryModel: Identifiable>(
        _: Text, entries _: [EntryModel], entryLabel _: KeyPath<EntryModel, String>,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries.
    /// - Parameters:
    ///   - rotorLabel: Localized label identifying this Rotor to the user.
    ///   - entries: An array of identifiable values that will be used to generate the entries of the Rotor. The identifiers of the Identifiable values must match up with identifiers in a ForEach or explicit id calls within the ScrollView. When the user navigates to entries from this Rotor, OpenSwiftUI will automatically scroll them into place as needed.
    ///   - entryLabel: Key path on the Identifiable type that can be used to get a user-visible label for every Rotor entry. This is used on Windows when the user opens the list of entries for the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor<EntryModel: Identifiable>(
        _: LocalizedStringKey, entries _: [EntryModel],
        entryLabel _: KeyPath<EntryModel, String>,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries.
    /// - Parameters:
    ///   - rotorLabel: Localized label identifying this Rotor to the user.
    ///   - entries: An array of identifiable values that will be used to generate the entries of the Rotor. The identifiers of the Identifiable values must match up with identifiers in a ForEach or explicit id calls within the ScrollView. When the user navigates to entries from this Rotor, OpenSwiftUI will automatically scroll them into place as needed.
    ///   - entryLabel: Key path on the Identifiable type that can be used to get a user-visible label for every Rotor entry. This is used on Windows when the user opens the list of entries for the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor<EntryModel: Identifiable>(
        _: AccessibilitySystemRotor, entries _: [EntryModel],
        entryLabel _: KeyPath<EntryModel, String>,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries.
    /// - Parameters:
    ///   - rotorLabel: Localized label identifying this Rotor to the user.
    ///   - entries: An array of identifiable values that will be used to generate the entries of the Rotor. The identifiers of the Identifiable values must match up with identifiers in a ForEach or explicit id calls within the ScrollView. When the user navigates to entries from this Rotor, OpenSwiftUI will automatically scroll them into place as needed.
    ///   - entryLabel: Key path on the Identifiable type that can be used to get a user-visible label for every Rotor entry. This is used on Windows when the user opens the list of entries for the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor<EntryModel: Identifiable>(
        _: some StringProtocol, entries _: [EntryModel], entryLabel _: KeyPath<EntryModel, String>,
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries for each of the specified ranges.
    /// The Rotor will be attached to the current Accessibility element, and each entry will go the specified range of that element.
    /// - Parameters:
    ///   - label: Localized label identifying this Rotor to the user.
    ///   - textRanges: An array of ranges that will be used to generate the entries of the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor(_: Text, textRanges _: [Range<String.Index>])
        -> some View
    {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries for each of the specified ranges.
    /// The Rotor will be attached to the current Accessibility element, and each entry will go the specified range of that element.
    /// - Parameters:
    ///   - label: Localized label identifying this Rotor to the user.
    ///   - textRanges: An array of ranges that will be used to generate the entries of the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor(
        _: LocalizedStringKey, textRanges _: [Range<String.Index>],
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries for each of the specified ranges.
    /// The Rotor will be attached to the current Accessibility element, and each entry will go the specified range of that element.
    /// - Parameters:
    ///   - label: Localized label identifying this Rotor to the user.
    ///   - textRanges: An array of ranges that will be used to generate the entries of the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor(
        _: AccessibilitySystemRotor, textRanges _: [Range<String.Index>],
    ) -> some View {
        fatalError()
    }

    /// Create an Accessibility Rotor with the specified user-visible label and entries for each of the specified ranges.
    /// The Rotor will be attached to the current Accessibility element, and each entry will go the specified range of that element.
    /// - Parameters:
    ///   - label: Localized label identifying this Rotor to the user.
    ///   - textRanges: An array of ranges that will be used to generate the entries of the Rotor.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotor(_: some StringProtocol, textRanges _: [Range<String.Index>])
        -> some View
    {
        fatalError()
    }

    // MARK: - Configuring rotors

    /// Defines an explicit identifier tying an Accessibility element for this view to an entry in an Accessibility Rotor.
    /// - Parameters:
    ///   - id: An arbitrary hashable identifier. Pass this same value when initializing an AccessibilityRotorEntry.
    ///   - namespace: A namespace created with @Namespace(). Pass this same namespace when initializing an AccessibilityRotorEntry.
    /// - Returns: The modified view.
    nonisolated func accessibilityRotorEntry<ID: Hashable>(id _: ID, in _: Namespace.ID)
        -> some View
    {
        fatalError()
    }

    /// Links multiple accessibility elements so that the user can quickly navigate from one element to another, even when the elements are not near each other in the accessibility hierarchy.
    /// This can be useful to allow quickly jumping between content in a list and the same content shown in a detail view, for example.
    /// All elements marked with accessibilityLinkedGroup with the same namespace and identifier will be linked together.
    /// - Parameters:
    ///   - id: A hashable identifier used to separate sets of linked elements within the same namespace. Elements with matching namespace and id will be linked together.
    ///   - namespace: The namespace to use to organize linked accessibility elements. All elements marked with accessibilityLink in this namespace and with the specified id will be linked together.
    /// - Returns: The modified view.
    nonisolated func accessibilityLinkedGroup<ID: Hashable>(id _: ID, in _: Namespace.ID)
        -> some View
    {
        fatalError()
    }

    /// Sets the sort priority order for this view’s accessibility element, relative to other elements at the same level.
    /// Higher numbers are sorted first. The default sort priority is zero.
    nonisolated func accessibilitySortPriority(_: Double) -> ModifiedContent<
        Self, AccessibilityAttachmentModifier,
    > {
        fatalError()
    }
}
