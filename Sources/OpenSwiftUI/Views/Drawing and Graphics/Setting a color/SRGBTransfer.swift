//
// SRGBTransfer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The sRGB transfer functions (IEC 61966-2-1), shared by `Color`, gradients and both backends.
///
/// Negative inputs are mirrored (`f(-v) == -f(v)`) so extended-range colors survive a round trip.
enum SRGBTransfer {

    /// Converts an sRGB-encoded component to a linear component.
    static func decode(_ v: Double) -> Double {
        if v < 0 { return -decode(-v) }
        return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
    }

    /// Converts a linear component to an sRGB-encoded component. The exact inverse of ``decode(_:)``.
    static func encode(_ v: Double) -> Double {
        if v < 0 { return -encode(-v) }
        return v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055
    }
}
