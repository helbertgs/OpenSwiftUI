//
// KeyboardShortcut+Localization.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 22, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

extension KeyboardShortcut {
  /// Options for how a keyboard shortcut participates in automatic localization.
  ///
  /// A shortcut's `key` that is defined on an US-English keyboard
  /// layout might not be reachable on international layouts.
  /// For example the shortcut `⌘[` works well for the US layout but is
  /// hard to reach for German users.
  /// On the German keyboard layout, pressing `⌥5` will produce
  /// `[`, which causes the shortcut to become `⌥⌘5`.
  /// If configured, which is the default behavior, automatic shortcut
  /// remapping will convert it to `⌘Ö`.
  ///
  /// In addition to that, some keyboard shortcuts carry information
  /// about directionality.
  /// Right-aligning a block of text or seeking forward in context of music
  /// playback are such examples. These kinds of shortcuts benefit from the option
  /// ``KeyboardShortcut/Localization-swift.struct/withoutMirroring``
  /// to tell the system that they won't be flipped when running in a
  /// right-to-left context.
  public struct Localization: Equatable, Hashable, Sendable {

    // MARK: - Property(ies).

    let style: Style

    // MARK: - Static Property(ies).

    /// Remap shortcuts to their international counterparts, mirrored for
    /// right-to-left usage if appropriate.
    ///
    /// This is the default configuration.
    public static let automatic: KeyboardShortcut.Localization = .init(style: .automatic)

    /// Don't mirror shortcuts.
    ///
    /// In addition to that, some keyboard shortcuts carry information
    /// about directionality.
    /// Right-aligning a block of text or seeking forward in context of music
    /// playback are such examples. These kinds of shortcuts benefit from the option
    /// ``KeyboardShortcut/Localization-swift.struct/withoutMirroring``
    /// to tell the system that they won't be flipped when running in a
    /// right-to-left context.
    public struct Localization : Equatable, Hashable, Sendable {

        // MARK: - Property(ies).
        
        let style: Style

        // MARK: - Static Property(ies).
        
        /// Remap shortcuts to their international counterparts, mirrored for
        /// right-to-left usage if appropriate.
        ///
        /// This is the default configuration.
        public static let automatic: KeyboardShortcut.Localization = .init(style: .automatic)
        
        /// Don't mirror shortcuts.
        ///
        /// Use this for shortcuts that always have a specific directionality, like
        /// aligning something on the right.
        ///
        /// Don't use this option for navigational shortcuts like "Go Back" because navigation
        /// is flipped in right-to-left contexts.
        public static let withoutMirroring: KeyboardShortcut.Localization = .init(style: .withoutMirroring)
        
        /// Don't use automatic shortcut remapping.
        ///
        /// When you use this mode, you have to take care of international use-cases separately.
        public static let custom: KeyboardShortcut.Localization = .init(style: .custom)
        
        // MARK: - Constructor(s).
        
        init(style: Style) {
            self.style = style
        }
        
        // MARK: - Enum
        
        enum Style : Equatable, Hashable, Sendable {
            case automatic
            case custom
            case withoutMirroring
        }
    }

    // MARK: - Enum

    enum Style {
      case automatic
      case custom
      case withoutMirroring
    }
  }
}
