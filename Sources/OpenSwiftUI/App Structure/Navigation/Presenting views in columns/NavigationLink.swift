//
// NavigationLink.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A view that controls a navigation presentation.
///
/// People click or tap a navigation link to present a view inside a
/// ``NavigationStack`` or ``NavigationSplitView``. You control the visual
/// appearance of the link by providing view content in the link's `label`
/// closure. For example, you can use a ``Label`` to display a link:
///
///     NavigationLink {
///         FolderDetail(id: workFolder.id)
///     } label: {
///         Label("Work Folder", systemImage: "folder")
///     }
///
/// For a link composed only of text, you can use one of the convenience
/// initializers that takes a string and creates a ``Text`` view for you:
///
///     NavigationLink("Work Folder") {
///         FolderDetail(id: workFolder.id)
///     }
///
/// ### Link to a destination view
///
/// You can perform navigation by initializing a link with a destination view
/// that you provide in the `destination` closure. For example, consider a
/// `ColorDetail` view that fills itself with a color:
///
///     struct ColorDetail: View {
///         var color: Color
///
///         var body: some View {
///             color.navigationTitle(color.description)
///         }
///     }
///
/// The following ``NavigationStack`` presents three links to color detail
/// views:
///
///     NavigationStack {
///         List {
///             NavigationLink("Mint") { ColorDetail(color: .mint) }
///             NavigationLink("Pink") { ColorDetail(color: .pink) }
///             NavigationLink("Teal") { ColorDetail(color: .teal) }
///         }
///         .navigationTitle("Colors")
///     }
///
/// ### Create a presentation link
///
/// Alternatively, you can use a navigation link to perform navigation based
/// on a presented data value. To support this, use the
/// ``View/navigationDestination(for:destination:)`` view modifier
/// inside a navigation stack to associate a view with a kind of data, and
/// then present a value of that data type from a navigation link. The
/// following example reimplements the previous example as a series of
/// presentation links:
///
///     NavigationStack {
///         List {
///             NavigationLink("Mint", value: Color.mint)
///             NavigationLink("Pink", value: Color.pink)
///             NavigationLink("Teal", value: Color.teal)
///         }
///         .navigationDestination(for: Color.self) { color in
///             ColorDetail(color: color)
///         }
///         .navigationTitle("Colors")
///     }
///
/// Separating the view from the data facilitates programmatic navigation
/// because you can manage navigation state by recording the presented data.
///
/// ### Control a presentation link programmatically
///
/// To navigate programmatically, introduce a state variable that tracks the
/// items on a stack. For example, you can create an array of colors to
/// store the stack state from the previous example, and initialize it as
/// an empty array to start with an empty stack:
///
///     @State private var colors: [Color] = []
///
/// Then pass a ``Binding`` to the state to the navigation stack:
///
///     NavigationStack(path: $colors) {
///         // ...
///     }
///
/// You can use the array to observe the current state of the stack. You can
/// also modify the array to change the contents of the stack. For example,
/// you can programmatically add ``ShapeStyle/blue`` to the array, and
/// navigation to a new color detail view using the following method:
///
///     func showBlue() {
///         colors.append(.blue)
///     }
///
/// ### Coordinate with a list
///
/// You can also use a navigation link to control ``List`` selection in a
/// ``NavigationSplitView``:
///
///     let colors: [Color] = [.mint, .pink, .teal]
///     @State private var selection: Color? // Nothing selected by default.
///
///     var body: some View {
///         NavigationSplitView {
///             List(colors, id: \.self, selection: $selection) { color in
///                 NavigationLink(color.description, value: color)
///             }
///         } detail: {
///             if let color = selection {
///                 ColorDetail(color: color)
///             } else {
///                 Text("Pick a color")
///             }
///         }
///     }
///
/// The list coordinates with the navigation logic so that changing the
/// selection state variable in another part of your code activates the
/// navigation link with the corresponding color. Similarly, if someone
/// chooses the navigation link associated with a particular color, the
/// list updates the selection value that other parts of your code can read.
public struct NavigationLink<Label, Destination> : View, ~Sendable where Label : View, Destination : View {

    /// Creates a navigation link that presents the destination view.
    /// - Parameters:
    ///   - destination: A view for the navigation link to present.
    ///   - label: A content builder to produce a label describing the `destination`
    ///    to present.
    public init(@ContentBuilder destination: () -> Destination, @ContentBuilder label: () -> Label) {
        fatalError("Not implemented yet")
    }

    /// The content and behavior of the view.
    ///
    /// When you implement a custom view, you must implement a computed
    /// `body` property to provide the content for your view. Return a view
    /// that's composed of built-in views that SwiftUI provides, plus other
    /// composite views that you've already defined:
    ///
    ///     struct MyView: View {
    ///         var body: some View {
    ///             Text("Hello, World!")
    ///         }
    ///     }
    ///
    /// For more information about composing views and a view hierarchy,
    /// see <doc:Declaring-a-Custom-View>.
    public var body: some View {
        fatalError("Not implemented yet")
    }

    /// The type of view representing the body of this view.
    ///
    /// When you create a custom view, Swift infers this type from your
    /// implementation of the required ``View/body-swift.property`` property.
    public typealias Body = Never
}

extension NavigationLink where Destination == Never {

    /// Creates a navigation link that presents the view corresponding to a
    /// value.
    ///
    /// When someone activates the navigation link that this initializer
    /// creates, SwiftUI looks for a nearby
    /// ``View/navigationDestination(for:destination:)`` view modifier
    /// with a `data` input parameter that matches the type of this
    /// initializer's `value` input, with one of the following outcomes:
    ///
    /// * If SwiftUI finds a matching modifier within the view hierarchy of an
    ///   enclosing ``NavigationStack``, it pushes the modifier's corresponding
    ///   `destination` view onto the stack.
    /// * If SwiftUI finds a matching modifier in the view hierarchy of a stack
    ///   that's in a later column of a ``NavigationSplitView``, it puts the
    ///   modifier's destination view as the first and only item onto the stack
    ///   while preserving the stack's root view.
    /// * If there's no matching modifier, but the link appears in a ``List``
    ///   with selection inside a leading column of a navigation split view,
    ///   the link updates the selection, which might affect the appearance of
    ///   a trailing view. For an example of this, see ``NavigationLink``.
    /// * In other cases, the link doesn't do anything.
    ///
    /// If you want to be able to serialize a ``NavigationPath`` that includes
    /// this link, use a `value` that conforms to the
    /// <doc://com.apple.documentation/documentation/Swift/Codable> protocol.
    ///
    /// - Parameters:
    ///   - value: An optional value to present.
    ///     When the user selects the link, SwiftUI stores a copy of the value.
    ///     Pass a `nil` value to disable the link.
    ///   - label: A label that describes the view that this link presents.
    public init<P>(value: P?, @ContentBuilder label: () -> Label) where P : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a navigation link that presents the view corresponding to a
    /// value, with a text label that the link generates from a
    /// localized string key.
    ///
    /// When someone activates the navigation link that this initializer
    /// creates, SwiftUI looks for a nearby
    /// ``View/navigationDestination(for:destination:)`` view modifier
    /// with a `data` input parameter that matches the type of this
    /// initializer's `value` input, with one of the following outcomes:
    ///
    /// * If SwiftUI finds a matching modifier within the view hierarchy of an
    ///   enclosing ``NavigationStack``, it pushes the modifier's corresponding
    ///   `destination` view onto the stack.
    /// * If SwiftUI finds a matching modifier in the view hierarchy of a stack
    ///   that's in a later column of a ``NavigationSplitView``, it puts the
    ///   modifier's destination view as the first and only item onto the stack
    ///   while preserving the stack's root view.
    /// * If there's no matching modifier, but the link appears in a ``List``
    ///   with selection inside a leading column of a navigation split view,
    ///   the link updates the selection, which might affect the appearance of
    ///   a trailing view. For an example of this, see ``NavigationLink``.
    /// * In other cases, the link doesn't do anything.
    ///
    /// If you want to be able to serialize a ``NavigationPath`` that includes
    /// this link, use a `value` that conforms to the
    /// <doc://com.apple.documentation/documentation/Swift/Codable> protocol.
    ///
    /// - Parameters:
    ///   - titleKey: A localized string that describes the view that this link
    ///     presents.
    ///   - value: An optional value to present.
    ///     When the user selects the link, SwiftUI stores a copy of the value.
    ///     Pass a `nil` value to disable the link.
    public init<P>(_ titleKey: LocalizedStringKey, value: P?) where Label == Text, P : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a navigation link that presents the view corresponding to a
    /// value, with a text label that the link generates from a
    /// localized string resource.
    ///
    /// When someone activates the navigation link that this initializer
    /// creates, SwiftUI looks for a nearby
    /// ``View/navigationDestination(for:destination:)`` view modifier
    /// with a `data` input parameter that matches the type of this
    /// initializer's `value` input, with one of the following outcomes:
    ///
    /// * If SwiftUI finds a matching modifier within the view hierarchy of an
    ///   enclosing ``NavigationStack``, it pushes the modifier's corresponding
    ///   `destination` view onto the stack.
    /// * If SwiftUI finds a matching modifier in the view hierarchy of a stack
    ///   that's in a later column of a ``NavigationSplitView``, it puts the
    ///   modifier's destination view as the first and only item onto the stack
    ///   while preserving the stack's root view.
    /// * If there's no matching modifier, but the link appears in a ``List``
    ///   with selection inside a leading column of a navigation split view,
    ///   the link updates the selection, which might affect the appearance of
    ///   a trailing view. For an example of this, see ``NavigationLink``.
    /// * In other cases, the link doesn't do anything.
    ///
    /// If you want to be able to serialize a ``NavigationPath`` that includes
    /// this link, use a `value` that conforms to the
    /// <doc://com.apple.documentation/documentation/Swift/Codable> protocol.
    ///
    /// - Parameters:
    ///   - titleResource: A localized string that describes the view that this
    ///     link presents.
    ///   - value: An optional value to present.
    ///     When the user selects the link, SwiftUI stores a copy of the value.
    ///     Pass a `nil` value to disable the link.
    public init<P>(_ titleResource: LocalizedStringResource, value: P?) where Label == Text, P : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a navigation link that presents the view corresponding to a
    /// value, with a text label that the link generates from a
    /// title string.
    ///
    /// When someone activates the navigation link that this initializer
    /// creates, SwiftUI looks for a nearby
    /// ``View/navigationDestination(for:destination:)`` view modifier
    /// with a `data` input parameter that matches the type of this
    /// initializer's `value` input, with one of the following outcomes:
    ///
    /// * If SwiftUI finds a matching modifier within the view hierarchy of an
    ///   enclosing ``NavigationStack``, it pushes the modifier's corresponding
    ///   `destination` view onto the stack.
    /// * If SwiftUI finds a matching modifier in the view hierarchy of a stack
    ///   that's in a later column of a ``NavigationSplitView``, it puts the
    ///   modifier's destination view as the first and only item onto the stack
    ///   while preserving the stack's root view.
    /// * If there's no matching modifier, but the link appears in a ``List``
    ///   with selection inside a leading column of a navigation split view,
    ///   the link updates the selection, which might affect the appearance of
    ///   a trailing view. For an example of this, see ``NavigationLink``.
    /// * In other cases, the link doesn't do anything.
    ///
    /// If you want to be able to serialize a ``NavigationPath`` that includes
    /// this link, use a `value` that conforms to the
    /// <doc://com.apple.documentation/documentation/Swift/Codable> protocol.
    ///
    /// - Parameters:
    ///   - title: A string that describes the view that this link presents.
    ///   - value: An optional value to present.
    ///     When the user selects the link, SwiftUI stores a copy of the value.
    ///     Pass a `nil` value to disable the link.
    public init<S, P>(_ title: S, value: P?) where Label == Text, S : StringProtocol, P : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a navigation link that presents the view corresponding to a
    /// codable value.
    ///
    /// When someone activates the navigation link that this initializer
    /// creates, SwiftUI looks for a nearby
    /// ``View/navigationDestination(for:destination:)`` view modifier
    /// with a `data` input parameter that matches the type of this
    /// initializer's `value` input, with one of the following outcomes:
    ///
    /// * If SwiftUI finds a matching modifier within the view hierarchy of an
    ///   enclosing ``NavigationStack``, it pushes the modifier's corresponding
    ///   `destination` view onto the stack.
    /// * If SwiftUI finds a matching modifier in the view hierarchy of a stack
    ///   that's in a later column of a ``NavigationSplitView``, it puts the
    ///   modifier's destination view as the first and only item onto the stack
    ///   while preserving the stack's root view.
    /// * If there's no matching modifier, but the link appears in a ``List``
    ///   with selection inside a leading column of a navigation split view,
    ///   the link updates the selection, which might affect the appearance of
    ///   a trailing view. For an example of this, see ``NavigationLink``.
    /// * In other cases, the link doesn't do anything.
    ///
    /// Because this initializer takes a value that conforms to the
    /// <doc://com.apple.documentation/documentation/Swift/Codable> protocol,
    /// you ensure that a ``NavigationPath`` that includes this link can produce
    /// a non-`nil` value for its ``NavigationPath/codable`` property. This
    /// helps to make the path serializable.
    ///
    /// - Parameters:
    ///   - value: An optional value to present.
    ///     When the user selects the link, SwiftUI stores a copy of the value.
    ///     Pass a `nil` value to disable the link.
    ///   - label: A label that describes the view that this link presents.
    public init<P>(value: P?, @ContentBuilder label: () -> Label) where P : Decodable, P : Encodable, P : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a navigation link that presents the view corresponding to a
    /// codable value, with a text label that the link generates from a
    /// localized string key.
    ///
    /// When someone activates the navigation link that this initializer
    /// creates, SwiftUI looks for a nearby
    /// ``View/navigationDestination(for:destination:)`` view modifier
    /// with a `data` input parameter that matches the type of this
    /// initializer's `value` input, with one of the following outcomes:
    ///
    /// * If SwiftUI finds a matching modifier within the view hierarchy of an
    ///   enclosing ``NavigationStack``, it pushes the modifier's corresponding
    ///   `destination` view onto the stack.
    /// * If SwiftUI finds a matching modifier in the view hierarchy of a stack
    ///   that's in a later column of a ``NavigationSplitView``, it puts the
    ///   modifier's destination view as the first and only item onto the stack
    ///   while preserving the stack's root view.
    /// * If there's no matching modifier, but the link appears in a ``List``
    ///   with selection inside a leading column of a navigation split view,
    ///   the link updates the selection, which might affect the appearance of
    ///   a trailing view. For an example of this, see ``NavigationLink``.
    /// * In other cases, the link doesn't do anything.
    ///
    /// Because this initializer takes a value that conforms to the
    /// <doc://com.apple.documentation/documentation/Swift/Codable> protocol,
    /// you ensure that a ``NavigationPath`` that includes this link can produce
    /// a non-`nil` value for its ``NavigationPath/codable`` property. This
    /// helps to make the path serializable.
    ///
    /// - Parameters:
    ///   - titleKey: A localized string that describes the view that this link
    ///     presents.
    ///   - value: An optional value to present. When someone
    ///     taps or clicks the link, SwiftUI stores a copy of the value.
    ///     Pass a `nil` value to disable the link.
    public init<P>(_ titleKey: LocalizedStringKey, value: P?) where Label == Text, P : Decodable, P : Encodable, P : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a navigation link that presents the view corresponding to a
    /// codable value, with a text label that the link generates from a
    /// localized string resource.
    ///
    /// When someone activates the navigation link that this initializer
    /// creates, SwiftUI looks for a nearby
    /// ``View/navigationDestination(for:destination:)`` view modifier
    /// with a `data` input parameter that matches the type of this
    /// initializer's `value` input, with one of the following outcomes:
    ///
    /// * If SwiftUI finds a matching modifier within the view hierarchy of an
    ///   enclosing ``NavigationStack``, it pushes the modifier's corresponding
    ///   `destination` view onto the stack.
    /// * If SwiftUI finds a matching modifier in the view hierarchy of a stack
    ///   that's in a later column of a ``NavigationSplitView``, it puts the
    ///   modifier's destination view as the first and only item onto the stack
    ///   while preserving the stack's root view.
    /// * If there's no matching modifier, but the link appears in a ``List``
    ///   with selection inside a leading column of a navigation split view,
    ///   the link updates the selection, which might affect the appearance of
    ///   a trailing view. For an example of this, see ``NavigationLink``.
    /// * In other cases, the link doesn't do anything.
    ///
    /// Because this initializer takes a value that conforms to the
    /// <doc://com.apple.documentation/documentation/Swift/Codable> protocol,
    /// you ensure that a ``NavigationPath`` that includes this link can produce
    /// a non-`nil` value for its ``NavigationPath/codable`` property. This
    /// helps to make the path serializable.
    ///
    /// - Parameters:
    ///   - titleResource: A localized string that describes the view that this
    ///     link presents.
    ///   - value: An optional value to present. When someone
    ///     taps or clicks the link, SwiftUI stores a copy of the value.
    ///     Pass a `nil` value to disable the link.
    public init<P>(_ titleResource: LocalizedStringResource, value: P?) where Label == Text, P : Decodable, P : Encodable, P : Hashable {
        fatalError("Not implemented yet")
    }

    /// Creates a navigation link that presents the view corresponding to a
    /// codable value, with a text label that the link generates from a
    /// title string.
    ///
    /// When someone activates the navigation link that this initializer
    /// creates, SwiftUI looks for a nearby
    /// ``View/navigationDestination(for:destination:)`` view modifier
    /// with a `data` input parameter that matches the type of this
    /// initializer's `value` input, with one of the following outcomes:
    ///
    /// * If SwiftUI finds a matching modifier within the view hierarchy of an
    ///   enclosing ``NavigationStack``, it pushes the modifier's corresponding
    ///   `destination` view onto the stack.
    /// * If SwiftUI finds a matching modifier in the view hierarchy of a stack
    ///   that's in a later column of a ``NavigationSplitView``, it puts the
    ///   modifier's destination view as the first and only item onto the stack
    ///   while preserving the stack's root view.
    /// * If there's no matching modifier, but the link appears in a ``List``
    ///   with selection inside a leading column of a navigation split view,
    ///   the link updates the selection, which might affect the appearance of
    ///   a trailing view. For an example of this, see ``NavigationLink``.
    /// * In other cases, the link doesn't do anything.
    ///
    /// Because this initializer takes a value that conforms to the
    /// <doc://com.apple.documentation/documentation/Swift/Codable> protocol,
    /// you ensure that a ``NavigationPath`` that includes this link can produce
    /// a non-`nil` value for its ``NavigationPath/codable`` property. This
    /// helps to make the path serializable.
    ///
    /// - Parameters:
    ///   - title: A string that describes the view that this link presents.
    ///   - value: An optional value to present.
    ///     When the user selects the link, SwiftUI stores a copy of the value.
    ///     Pass a `nil` value to disable the link.
    public init<S, P>(_ title: S, value: P?) where Label == Text, S : StringProtocol, P : Decodable, P : Encodable, P : Hashable {
        fatalError("Not implemented yet")
    }
}

extension NavigationLink where Label == Text {

    /// Creates a navigation link that presents a destination view, with a text
    /// label that the link generates from a localized string key.
    /// - Parameters:
    ///   - titleKey: A localized string key for creating a text label.
    ///   - destination: A view for the navigation link to present.
    public init(_ titleKey: LocalizedStringKey, @ContentBuilder destination: () -> Destination) {
        fatalError("Not implemented yet")
    }

    /// Creates a navigation link that presents a destination view, with a text
    /// label that the link generates from a localized string resource.
    /// - Parameters:
    ///   - titleResource: A localized string resource for creating a text label.
    ///   - destination: A view for the navigation link to present.
    public init(_ titleResource: LocalizedStringResource, @ContentBuilder destination: () -> Destination) {
        fatalError("Not implemented yet")
    }

    /// Creates a navigation link that presents a destination view, with a text
    /// label that the link generates from a title string.
    /// - Parameters:
    ///   - title: A string for creating a text label.
    ///   - destination: A view for the navigation link to present.
    public init<S>(_ title: S, @ContentBuilder destination: () -> Destination) where S : StringProtocol {
        fatalError("Not implemented yet")
    }
}
