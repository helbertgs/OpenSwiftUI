//
// GestureStore.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// What a gesture keeps between events: one slot per primitive or modifier, numbered in the order the gesture is built.
@MainActor
final class GestureStore {
    var values: [Int: Any] = [:]
}