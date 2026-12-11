//
// EnvironmentValues+accessibilityInvertColors.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 13, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

extension EnvironmentValues {
    // Whether the system preference for Invert Colors is enabled.
    // If this property’s value is true then the display will be inverted.
    // In these cases it may be needed for UI drawing to be adjusted to in order to display optimally when inverted.
    var accessibilityInvertColors: Bool {
        get { self[AccessibilityInvertColorsEntryKey.self] }
        set { self[AccessibilityInvertColorsEntryKey.self] = newValue }
    }
}

private struct AccessibilityInvertColorsEntryKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}
