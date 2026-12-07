//
// DisplayIDKey.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 2, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import Swift

struct DisplayIDKey : EnvironmentKey {
    static var defaultValue: Int? {
        nil
    }
}

extension EnvironmentValues {
    var displayID : Int? {
        get { self[DisplayIDKey.self] }
        set { self[DisplayIDKey.self] = newValue }
    }
}
