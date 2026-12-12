//
// GestureStatus.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The status of a gesture after an event has been processed.
enum GestureStatus<Value> {
    /// Waiting for what starts it.
    case possible
    /// Under way but not claiming the input yet (a long press that is still being held).
    case pending(Value)
    /// Recognized and claiming the input: gestures that compete with it fail.
    case active(Value)
    /// The gesture has ended successfully.
    case ended(Value)
    /// The gesture has failed to recognize.
    case failed

    var value: Value? {
        switch self {
        case let .pending(value), let .active(value), let .ended(value): value
        case .possible, .failed: nil
        }
    }

    func map<T>(_ transform: (Value) -> T) -> GestureStatus<T> {
        switch self {
        case .possible: .possible
        case let .pending(value): .pending(transform(value))
        case let .active(value): .active(transform(value))
        case let .ended(value): .ended(transform(value))
        case .failed: .failed
        }
    }
}