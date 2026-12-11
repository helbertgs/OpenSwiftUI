//
// AccessibilityPropertiesEntry.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Sep 21, 2024.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

class AccessibilityPropertiesEntry<Value> {
    let typedValue: Value

    init(typedValue: Value) {
        self.typedValue = typedValue
    }
}
