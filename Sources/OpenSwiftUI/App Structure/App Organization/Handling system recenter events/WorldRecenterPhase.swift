//
// WorldRecenterPhase.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A type that represents information associated with a phase of a
/// system recenter event. Values of this type are passed to the closure
/// specified in View.onWorldRecenter(action:).
public enum WorldRecenterPhase : Equatable, Hashable, Sendable {

    /// The app has begun to fade out. It is not re-positioned yet.
    case began

    /// The app has begun to fade in after it has been re-positioned.
    case ended
}
