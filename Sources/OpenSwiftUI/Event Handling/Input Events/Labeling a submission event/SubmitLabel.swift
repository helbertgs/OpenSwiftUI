//
// SubmitLabel.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 22, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A semantic label describing the label of submission within a view hierarchy.
///
/// A submit label is a description of a submission action provided to a
/// view hierarchy using the ``View/onSubmit(of:_:)`` modifier.
public struct SubmitLabel : Equatable, Hashable, RawRepresentable, Sendable {

    /// Defines a submit label with text of "Done".
    public static let done: SubmitLabel = .init(rawValue: 1)

    /// Defines a submit label with text of "Go".
    public static let go: SubmitLabel = .init(rawValue: 2)

    /// Defines a submit label with text of "Send".
    public static let send: SubmitLabel = .init(rawValue: 4)

    /// Defines a submit label with text of "Join".
    public static let join: SubmitLabel = .init(rawValue: 8)

    /// Defines a submit label with text of "Route".
    public static let route: SubmitLabel = .init(rawValue: 16)

    /// Defines a submit label with text of "Search".
    public static let search: SubmitLabel = .init(rawValue: 32)

    /// Defines a submit label with text of "Return".
    public static let `return`: SubmitLabel = .init(rawValue: 64)

    /// Defines a submit label with text of "Next".
    public static let next: SubmitLabel = .init(rawValue: 128)

    /// Defines a submit label with text of "Continue".
    public static let `continue`: SubmitLabel = .init(rawValue: 256)

    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }
}
