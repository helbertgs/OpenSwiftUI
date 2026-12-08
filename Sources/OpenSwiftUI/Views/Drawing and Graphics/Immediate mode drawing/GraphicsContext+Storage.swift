//
// GraphicsContext+Storage.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 02, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Synchronization

extension GraphicsContext {

    /// The recorder that every copy of a context shares.
    ///
    /// Copies of a `GraphicsContext` keep their own state (transform, clips, opacity), but they all append to the same storage.
    final internal class Storage : Sendable {
        private let items = Mutex<[DisplayList.Item]>([])

        init() {}

        /// Appends one finished item.
        func append(_ item: DisplayList.Item) {
            items.withLock { $0.append(item) }
        }

        /// The list recorded so far.
        var displayList: DisplayList {
            DisplayList(items: items.withLock { $0 })
        }
    }

    /// One restriction on later draws, in the order it was pushed.
    enum ClipEntry : Equatable, Sendable {
        case path(Path, FillStyle, GraphicsContext.ClipOptions)
        case mask(DisplayList, GraphicsContext.ClipOptions)
    }
}
