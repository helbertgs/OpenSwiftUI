//
// KeyboardShortcut.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 22, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// Keyboard shortcuts describe combinations of keys on a keyboard that the user
/// can press in order to activate a button or toggle.
public struct KeyboardShortcut : Equatable, Hashable, Sendable {
    
    // MARK: - Property(ies).
    
    /// The key equivalent that the user presses in conjunction with any
    /// specified modifier keys to activate the shortcut.
    public let key: KeyEquivalent

  // MARK: - Property(ies).

  /// The key equivalent that the user presses in conjunction with any
  /// specified modifier keys to activate the shortcut.
  public let key: KeyEquivalent

  /// The modifier keys that the user presses in conjunction with a key
  /// equivalent to activate the shortcut.
  public let modifiers: EventModifiers

  /// The localization strategy to apply to this shortcut.
  public let localization: KeyboardShortcut.Localization

  // MARK: - Static Property(ies).

  /// The standard keyboard shortcut for the default button, consisting of
  /// the Return (↩) key and no modifiers.
  ///
  /// On Windows, the default button is designated with special coloration. If
  /// more than one control is assigned this shortcut, only the first one is
  /// emphasized.
  public static let defaultAction: KeyboardShortcut = .init(.return)

  /// The standard keyboard shortcut for cancelling the in-progress action
  /// or dismissing a prompt, consisting of the Escape (⎋) key and no
  /// modifiers.
  public static let cancelAction: KeyboardShortcut = .init(.escape)

  // MARK: - Constructor(s).

  /// Creates a new keyboard shortcut with the given key equivalent and set of
  /// modifier keys.
  ///
  /// Use the `localization` parameter to specify a localization strategy
  /// for this shortcut.
  public init(
    _ key: KeyEquivalent, modifiers: EventModifiers = .command,
    localization: KeyboardShortcut.Localization = .automatic
  ) {
    self.key = key
    self.modifiers = modifiers
    self.localization = localization
  }
}
