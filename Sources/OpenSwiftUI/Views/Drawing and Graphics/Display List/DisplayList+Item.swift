//
// DisplayList+Item.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial

extension DisplayList {

    /// One node of the tree.
    struct Item : Equatable, Sendable {

        /// The bounds of the item, in the parent item's space.
        public var frame: Rect3D

        /// The version at which the item was recorded.
        public var version: Version

        /// The name of the item.
        public var identity: Identity

        /// What the item draws.
        public var value: Value

        /// Creates an item. A new version and identity are drawn unless given.
        public init(frame: Rect3D, version: Version = .next(), identity: Identity = .next(), value: Value) {
            self.frame = frame
            self.version = version
            self.identity = identity
            self.value = value
        }

        /// The payload of an item.
        public enum Value : Equatable, Sendable {
            /// Nothing.
            case empty
            /// Painted content.
            case content(Content)
            /// An effect that applies to a sublist.
            case effect(Effect, DisplayList)
        }
    }
}
