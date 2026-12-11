//
// MoveCommandDirection.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 22, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// Specifies the direction of an arrow key movement.
public enum MoveCommandDirection : Equatable, Hashable, Sendable {
    case up
    case down
    case left
    case right
}
