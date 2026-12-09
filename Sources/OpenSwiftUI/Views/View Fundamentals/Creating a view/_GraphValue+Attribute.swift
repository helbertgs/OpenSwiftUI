//
// _GraphValue+Attribute.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension _GraphValue {

    /// The value as an attribute of `graph`. A constant value (`init(value:)`) becomes an input attribute.
    func attribute(in graph: Graph) -> Attribute<Value> {
        switch storage {
        case .attribute(let attribute): attribute
        case .value(let value): graph.input(name: "\(Value.self)", value)
        }
    }
}
