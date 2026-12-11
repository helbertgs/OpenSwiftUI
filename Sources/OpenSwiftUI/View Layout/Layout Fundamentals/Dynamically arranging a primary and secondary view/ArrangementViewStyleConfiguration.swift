//
// ArrangementViewStyleConfiguration.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The properties of an arrangement view used to create its custom style.
public struct ArrangementViewStyleConfiguration : Sendable {

    /// A type-erased view of the primary content of an arrangement view.
    public struct Primary : View, Sendable {

        /// The type of view representing the body of this view.
        ///
        /// When you create a custom view, Swift infers this type from your
        /// implementation of the required ``View/body-swift.property`` property.
        public typealias Body = Never
    }

    /// A type-erased view of the secondary content of an arrangement view.
    public struct Secondary : View, Sendable {

        /// The type of view representing the body of this view.
        ///
        /// When you create a custom view, Swift infers this type from your
        /// implementation of the required ``View/body-swift.property`` property.
        public typealias Body = Never
    }

    /// The primary view of the arrangement.
    public let primary: ArrangementViewStyleConfiguration.Primary

    /// The secondary view of the arrangement.
    public let secondary: ArrangementViewStyleConfiguration.Secondary

    init(
        primary: ArrangementViewStyleConfiguration.Primary,
        secondary: ArrangementViewStyleConfiguration.Secondary
    ) {
        self.primary = primary
        self.secondary = secondary
    }
}
