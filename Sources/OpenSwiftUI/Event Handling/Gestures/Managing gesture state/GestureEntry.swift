//
// GestureEntry.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// A gesture attached to a view, as the router sees it (ADR 0003, section 3.4).
struct GestureEntry {
    enum Priority {
        /// Deeper views first: the first gesture that becomes active wins.
        case normal
        /// Before the gestures of the subviews.
        case high
        /// Does not compete: it runs along with the others.
        case simultaneous
    }

    var priority: Priority
    var mask: GestureMask
    var run: (GestureEvent, GestureStore) -> GestureStatus<Void>
    var deadline: (GestureStore) -> Double?
    var reset: (GestureStore) -> Void
}