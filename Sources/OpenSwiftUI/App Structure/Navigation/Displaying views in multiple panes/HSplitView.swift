//
// HSplitView.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A layout container that arranges its children in a horizontal line and
/// allows the user to resize them using dividers placed between them.
public struct HSplitView<Content> : View, Sendable where Content : View {

    let content: () -> Content

    public init(@ContentBuilder content: @escaping () -> Content) {
        self.content = content
    }

    /// The type of view representing the body of this view.
    ///
    /// When you create a custom view, Swift infers this type from your
    /// implementation of the required ``View/body-swift.property`` property.
    public typealias Body = Never
}
