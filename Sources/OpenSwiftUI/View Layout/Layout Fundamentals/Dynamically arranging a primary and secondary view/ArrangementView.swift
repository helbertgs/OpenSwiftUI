//
// ArrangementView.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A view that arranges primary and secondary content using an adaptive
/// layout that responds to the environment.
public struct ArrangementView<Primary, Secondary> : View, Sendable where Primary : View, Secondary : View {

    let configuration: ArrangementViewStyleConfiguration

    /// Creates an arrangement view with a primary and secondary view.
    /// - Parameters:
    ///   - primary: The view to display as the primary content in
    ///     the arrangement.
    ///   - secondary: The view to display as the secondary content in
    ///     the arrangement.
    @available(*, unavailable)
    public init(
        @ContentBuilder primary: () -> Primary,
        @ContentBuilder secondary: () -> Secondary
    ) {
        self.configuration = .init(
            primary: .init(),
            secondary: .init()
        )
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

extension ArrangementView where Primary == ArrangementViewStyleConfiguration.Primary, Secondary == ArrangementViewStyleConfiguration.Secondary {

    /// Creates an arrangement view from a style configuration.
    public init(_ configuration: ArrangementViewStyleConfiguration) {
        self.configuration = configuration
    }
}
