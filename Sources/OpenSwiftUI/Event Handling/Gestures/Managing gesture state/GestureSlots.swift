//
// GestureSlots.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// Hands out the slots of a gesture while it is built, so the same gesture gets the same slots every time.
@MainActor
final class GestureSlots {
    private var next = 0
    func allocate() -> Int {
        defer { next += 1 }
        return next
    }
}
