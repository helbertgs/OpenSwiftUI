//
// _GraphValue.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jun 11, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// An opaque handle to an `Attribute` in the graph.
///
/// Views and modifiers receive a `_GraphValue` instead of a raw `Attribute`,
/// preserving the contract that nobody outside the graph manipulates storage
/// directly. Reading `.value` inside a `rule {}` automatically registers a
/// dependency.
@MainActor
public struct _GraphValue<Value> {

    let storage: _GraphValueStorage<Value>

    /// The current value of the wrapped attribute.
    ///
    /// Reading this inside a rule registers a dependency on the underlying attribute.
    var wrappedValue: Value {
        switch storage {
            case .attribute(let attribute): attribute.wrappedValue
            case .value(let v): v
        }
    }

    var projectedValue: Attribute<Value> {
        switch storage {
            case .attribute(let attribute): attribute
            default: fatalError()
        }
    }

    /// Creates a graph value that wraps the given attribute.
    ///
    /// - Parameter attribute: The attribute to wrap.
    init(attribute value: Attribute<Value>) {
        storage = .attribute(value)
    }

    init(value: Value) {
        storage = .value(value)
    }

    /// Projects a member of the wrapped value into its own graph value.
    ///
    /// When this graph value is backed by an attribute, the result is a derived
    /// attribute (a rule) that reads `keyPath` from the parent. The rule depends
    /// on the parent, so changes to the parent are propagated to the member —
    /// unlike copying `wrappedValue.member` into a new input, which would freeze
    /// the value at build time.
    ///
    /// When this graph value holds a constant, the member is read eagerly.
    ///
    /// The subscript has no argument label, so it is used as `value[\.member]`.
    /// (`value[keyPath: \.member]` is the language's own key-path subscript and
    /// resolves against `_GraphValue` itself.)
    ///
    /// - Parameter keyPath: The key path of the member to project.
    /// - Returns: A graph value for the member.
    subscript<T>(keyPath: KeyPath<Value, T>) -> _GraphValue<T> {
        switch storage {
            case .attribute(let attribute):
                _GraphValue<T>(attribute: attribute.graph.rule { attribute.wrappedValue[keyPath: keyPath] })
            case .value(let value):
                _GraphValue<T>(value: value[keyPath: keyPath])
        }
    }
}

extension _GraphValue {

    enum _GraphValueStorage<V> {
        case attribute(Attribute<V>)
        case value(V)
    }
}
