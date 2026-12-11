//
// EventModifiers.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 22, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A set of key modifiers that you can add to a gesture.
public struct EventModifiers : Equatable, Hashable, OptionSet, Sendable {

  /// The element type of the option set.
  ///
  /// To inherit all the default implementations from the `OptionSet` protocol,
  /// the `Element` type must be `Self`, the default.
  public typealias Element = EventModifiers

  /// The raw type that can be used to represent all values of the conforming
  /// type.
  ///
  /// Every distinct value of the conforming type has a corresponding unique
  /// value of the `RawValue` type, but there may be values of the `RawValue`
  /// type that don't have a corresponding value of the conforming type.
  public typealias RawValue = Int

  // MARK: - Property(ies).

  /// The raw value.
  public let rawValue: Int

  // MARK: - Static Property(ies).

  /// The Caps Lock key.
  public static let capsLock: EventModifiers = .init(rawValue: 1)

  /// The Shift key.
  public static let shift: EventModifiers = .init(rawValue: 2)

  /// The Control key.
  public static let control: EventModifiers = .init(rawValue: 4)

  /// The Option key.
  public static let option: EventModifiers = .init(rawValue: 8)

  /// The Command key.
  public static let command: EventModifiers = .init(rawValue: 16)

  /// Any key on the numeric keypad.
  public static let numericPad: EventModifiers = .init(rawValue: 32)

  /// All possible modifier keys.
  public static let all: EventModifiers = .init(rawValue: 63)

  // MARK: - Constructor(s).

  /// Creates a new set from a raw value.
  ///
  /// - Parameter rawValue: The raw value with which to create the key
  ///   modifier.
  public init(rawValue: Int) {
    self.rawValue = rawValue
  }
}
