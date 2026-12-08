//
// ForegroundStyle.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jul 23, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// The foreground style in the environment.
///
/// Resolves to the style set by `foregroundStyle(_:)`, or to black, the light-scheme primary color, if none was set.
@frozen
public struct ForegroundStyle : ShapeStyle {

    @inlinable
    public init() { }

    /// The type of shape style this will resolve to.
    public typealias Resolved = AnyShapeStyle

    public func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        environment.foregroundStyle ?? AnyShapeStyle(Color.black)
    }
}

/// The environment key that holds the current foreground style.
struct ForegroundStyleKey : EnvironmentKey {
    static var defaultValue: AnyShapeStyle? {
        nil
    }
}

extension EnvironmentValues {

    /// The foreground style set by `foregroundStyle(_:)`, or `nil` for the default.
    var foregroundStyle: AnyShapeStyle? {
        get { self[ForegroundStyleKey.self] }
        set { self[ForegroundStyleKey.self] = newValue }
    }
}
