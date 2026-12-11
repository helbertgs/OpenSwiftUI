//
// Edge.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on May 11, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

public enum Edge : Int, CaseIterable, Equatable, Hashable {

    // MARK: - Case(s).

    case top
    case leading
    case bottom
    case trailing

    // MARK: - Type Alias.

    /// A type that can represent a collection of all values of this type.
    public typealias AllCases = [Edge]

    /// The raw type that can be used to represent all values of the conforming
    /// type.
    ///
    /// Every distinct value of the conforming type has a corresponding unique
    /// value of the `RawValue` type, but there may be values of the `RawValue`
    /// type that don't have a corresponding value of the conforming type.
    public typealias RawValue = Int

    // MARK: - Public Property(ies).

    /// The corresponding value of the raw type.
    ///
    /// A new instance initialized with `rawValue` will be equivalent to this
    /// instance. For example:
    ///
    ///     enum PaperSize: String {
    ///         case A4, A5, Letter, Legal
    ///     }
    ///
    ///     let selectedSize = PaperSize.Letter
    ///     print(selectedSize.rawValue)
    ///     // Prints "Letter"
    ///
    ///     print(selectedSize == PaperSize(rawValue: selectedSize.rawValue)!)
    ///     // Prints "true"
    public var rawValue: Int {
        switch self {
        case .top: 0
        case .leading: 1
        case .bottom: 2
        case .trailing: 3
        }
    }

    // MARK: - Static Property(ies).

    /// A collection of all values of this type.
    public static var allCases: [Edge] { [.top, .leading, .bottom, .trailing] }

    // MARK: - Constructor(s).

    /// Creates a new instance with the specified raw value.
    ///
    /// If there is no value of the type that corresponds with the specified raw
    /// value, this initializer returns `nil`. For example:
    ///
    ///     enum PaperSize: String {
    ///         case A4, A5, Letter, Legal
    ///     }
    ///
    ///     print(PaperSize(rawValue: "Legal"))
    ///     // Prints "Optional("PaperSize.Legal")"
    ///
    ///     print(PaperSize(rawValue: "Tabloid"))
    ///     // Prints "nil"
    ///
    /// - Parameter rawValue: The raw value to use for the new instance.
    @inlinable public init?(rawValue: Int8) {
        switch rawValue {
        case 0: self = .top
        case 1: self = .leading
        case 2: self = .bottom
        case 3: self = .trailing
        default: return nil
        }
    }
}

public extension Edge {
    /// An efficient set of `Edge`s.
    public struct Set : Equatable, Hashable, OptionSet, Sendable {

        // MARK: - Public Property(ies).

        /// The corresponding value of the raw type.
        ///
        /// A new instance initialized with `rawValue` will be equivalent to this
        /// instance. For example:
        ///
        ///     enum PaperSize: String {
        ///         case A4, A5, Letter, Legal
        ///     }
        ///
        ///     let selectedSize = PaperSize.Letter
        ///     print(selectedSize.rawValue)
        ///     // Prints "Letter"
        ///
        ///     print(selectedSize == PaperSize(rawValue: selectedSize.rawValue)!)
        ///     // Prints "true"
        public let rawValue: Int

        // MARK: - Static Property(ies).

        public static let top: Edge.Set = .init(rawValue: 1)
        public static let leading: Edge.Set = .init(rawValue: 2)
        public static let bottom: Edge.Set = .init(rawValue: 4)
        public static let trailing: Edge.Set = .init(rawValue: 8)
        public static let all: Edge.Set = .init(rawValue: 15)
        public static let horizontal: Edge.Set = .init(rawValue: 10)
        public static let vertical: Edge.Set = .init(rawValue: 5)

        // MARK: - Constructor(s).

        /// Creates a new option set from the given raw value.
        ///
        /// This initializer always succeeds, even if the value passed as `rawValue`
        /// exceeds the static properties declared as part of the option set. This
        /// example creates an instance of `ShippingOptions` with a raw value beyond
        /// the highest element, with a bit mask that effectively contains all the
        /// declared static members.
        ///
        ///     let extraOptions = ShippingOptions(rawValue: 255)
        ///     print(extraOptions.isStrictSuperset(of: .all))
        ///     // Prints "true"
        ///
        /// - Parameter rawValue: The raw value of the option set to create. Each bit
        ///   of `rawValue` potentially represents an element of the option set,
        ///   though raw values may include bits that are not defined as distinct
        ///   values of the `OptionSet` type.
        public init(rawValue: Int) {
            self.rawValue = rawValue
        }

        /// Creates an instance containing just `e`
        public init(_ e: Edge) {
            switch e {
            case .leading: rawValue = 2
            case .bottom: rawValue = 4
            case .trailing: rawValue = 8
            case .top: rawValue = 1
            }
        }
    }
}
