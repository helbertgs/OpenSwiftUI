//
// WindowAppearsFocusedKey.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 2, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

private struct WindowAppearsFocusedKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    public var windowAppearsFocused: Bool {
        get { self[WindowAppearsFocusedKey.self] }
        set { self[WindowAppearsFocusedKey.self] = newValue }
    }
}
