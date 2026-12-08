//
// AnyShapeStyle.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 28, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// A type-erased shape style.
///
/// Resolving an `AnyShapeStyle` resolves the wrapped style, so both reach the same ``GraphicsContext/ResolvedShading``.
public struct AnyShapeStyle : Equatable, Hashable, ShapeStyle, Sendable {

    /// The type of shape style this will resolve to: another erased style that holds a terminal value.
    public typealias Resolved = AnyShapeStyle

    let storage: Storage

    /// Create an instance from `style`.
    public init<S>(_ style: S) where S : ShapeStyle {
        storage = AnyShapeStyleBox(value: style)
    }

    init<T>(style: T) where T: ShapeStyle {
        self.init(style)
    }

    func `as`<T>(type: T.Type) -> T? where T : ShapeStyle {
        guard let style = storage as? AnyShapeStyleBox<T> else {
            return nil
        }
        return style.value
    }

    /// Resolves the wrapped style, as far as it can go in `environment`.
    public func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        guard let terminal = storage.terminalStyle(environment: environment, depth: 0) else {
            return self
        }
        return AnyShapeStyle(terminal)
    }
}

extension AnyShapeStyle {

    class Storage : Equatable, Hashable, @unchecked Sendable {

        func hash(into hasher: inout Hasher) {
            hasher.combine(ObjectIdentifier(self))
        }

        static func == (lhs: Storage, rhs: Storage) -> Bool {
            ObjectIdentifier(lhs) == ObjectIdentifier(rhs)
        }

        func terminalStyle(environment: EnvironmentValues, depth: Int) -> (any ResolvedShadingConvertible)? {
            nil
        }
    }

    final class AnyShapeStyleBox<Value> : Storage, @unchecked Sendable where Value : ShapeStyle {
        let value: Value

        init(value: Value) {
            self.value = value
        }

        override func terminalStyle(environment: EnvironmentValues, depth: Int) -> (any ResolvedShadingConvertible)? {
            value._terminalStyle(environment: environment, depth: depth)
        }
    }
}
