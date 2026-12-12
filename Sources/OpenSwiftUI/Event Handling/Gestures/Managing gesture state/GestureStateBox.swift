//
// GestureStateBox.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@MainActor
final class GestureStateBox<Value> :  Sendable {
    let attribute: Attribute<Value>

    init(attribute: Attribute<Value>) {
        self.attribute = attribute
    }

    struct Handle: DynamicPropertyBox {
        let box: GestureStateBox<Value>

        func update(property: inout GestureState<Value>, phase _: _GraphInputs.Phase) -> Bool {
            property._box = box
            return false
        }
    }
}