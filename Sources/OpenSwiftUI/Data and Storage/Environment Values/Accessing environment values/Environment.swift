//
// Environment.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 21, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

/// A property wrapper that reads a value from a view's environment.
///
/// Use the `Environment` property wrapper to read a value
/// stored in a view's environment. Indicate the value to read using an
/// ``EnvironmentValues`` key path in the property declaration. For example, you
/// can create a property that reads the color scheme of the current
/// view using the key path of the ``EnvironmentValues/colorScheme``
/// property:
///
///     @Environment(\.colorScheme) var colorScheme: ColorScheme
///
/// You can condition a view's content on the associated value, which
/// you read from the declared property's ``wrappedValue``. As with any property
/// wrapper, you access the wrapped value by directly referring to the property:
///
///     if colorScheme == .dark { // Checks the wrapped value.
///         DarkContent()
///     } else {
///         LightContent()
///     }
///
/// If the value changes, OpenSwiftUI updates any parts of your view that depend on
/// the value. For example, that might happen in the above example if the user
/// changes the Appearance settings.
///
/// You can use this property wrapper to read --- but not set --- an environment
/// value. OpenSwiftUI updates some environment values automatically based on system
/// settings and provides reasonable defaults for others. You can override some
/// of these, as well as set custom environment values that you define,
/// using the ``View/environment(_:_:)`` view modifier.
///
/// For the complete list of environment values provided by OpenSwiftUI, see the
/// properties of the ``EnvironmentValues`` structure. For information about
/// creating custom environment values, see the ``EnvironmentKey`` protocol.
@propertyWrapper
public struct Environment<Value>: DynamicProperty {
    private var content: Content

    /// The current value of the environment property.
    ///
    /// The wrapped value property provides primary access to the value's data.
    /// However, you don't access `wrappedValue` directly. Instead, you read the
    /// property variable created with the ``Environment`` property wrapper:
    ///
    ///     @Environment(\.colorScheme) var colorScheme: ColorScheme
    ///
    ///     var body: some View {
    ///         if colorScheme == .dark {
    ///             DarkContent()
    ///         } else {
    ///             LightContent()
    ///         }
    ///     }
    ///
    public var wrappedValue: Value {
        switch content {
        case let .keyPath(keyPath):
            EnvironmentValues()[keyPath: keyPath]
        case let .value(value):
            value
        }
    }

    /// Creates an environment property to read the specified key path.
    ///
    /// Don’t call this initializer directly. Instead, declare a property
    /// with the ``Environment`` property wrapper, and provide the key path of
    /// the environment value that the property should reflect:
    ///
    ///     struct MyView: View {
    ///         @Environment(\.colorScheme) var colorScheme: ColorScheme
    ///
    ///         // ...
    ///     }
    ///
    /// OpenSwiftUI automatically updates any parts of `MyView` that depend on
    /// the property when the associated environment value changes.
    /// You can't modify the environment value using a property like this.
    /// Instead, use the ``View/environment(_:_:)`` view modifier on a view to
    /// set a value for a view hierarchy.
    ///
    /// - Parameter keyPath: A key path to a specific resulting value.
    public init(_ keyPath: KeyPath<EnvironmentValues, Value>) {
        content = .keyPath(keyPath)
    }

    /// Registers the box that gives each copy of the view the environment of its node.
    @MainActor
    public static func _makeProperty(
        in buffer: inout _DynamicPropertyBuffer, container: _GraphValue<some Any>, fieldOffset: Int,
        inputs: inout _GraphInputs,
    ) {
        let field = withUnsafeBytes(of: container.wrappedValue) { bytes in
            (bytes.baseAddress! + fieldOffset).assumingMemoryBound(to: Environment<Value>.self).pointee
        }
        guard case let .keyPath(keyPath) = field.content else { return }
        buffer.append(
            EnvironmentBox<Value>(environment: inputs.environment, keyPath: keyPath),
            fieldOffset: fieldOffset,
        )
    }

    enum Content {
        case keyPath(KeyPath<EnvironmentValues, Value>)
        case value(Value)
    }
}

/// Reads one key of the node's environment into the view's `@Environment` field.
///
/// The read happens inside the node's `body` rule, so the rule depends on the environment attribute and,
/// through the property list's key tracking, only on the keys that were read.
@MainActor
struct EnvironmentBox<Value>: DynamicPropertyBox {
    let environment: Attribute<EnvironmentValues>
    let keyPath: KeyPath<EnvironmentValues, Value>

    func update(property: inout Environment<Value>, phase _: _GraphInputs.Phase) -> Bool {
        property.set(environment.wrappedValue[keyPath: keyPath])
        return true
    }
}

private extension Environment {
    mutating func set(_ value: Value) {
        content = .value(value)
    }
}
