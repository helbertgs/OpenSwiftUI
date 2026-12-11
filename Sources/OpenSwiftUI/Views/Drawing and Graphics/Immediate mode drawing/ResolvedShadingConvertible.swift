//
// ResolvedShadingConvertible.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A terminal resolved style: one that knows how to become a `ResolvedShading` once the bounds are known.
///
/// Adding a style means adopting this protocol; the backends never switch over style types.
protocol ResolvedShadingConvertible: ShapeStyle {
    /// The paint for this style when it fills a shape with the given bounds.
    func resolvedShading(in bounds: Rect3D) -> GraphicsContext.ResolvedShading
}

extension ShapeStyle {
    /// The deepest value reached by calling `resolve(in:)` repeatedly, if it is a `ResolvedShadingConvertible`.
    func _terminalStyle(environment: EnvironmentValues, depth: Int = 0) -> (any ResolvedShadingConvertible)? {
        if let convertible = self as? any ResolvedShadingConvertible {
            return convertible
        }
        if let erased = self as? AnyShapeStyle {
            return erased.storage.terminalStyle(environment: environment, depth: depth)
        }
        guard depth < 16 else { return nil }
        return resolve(in: environment)._terminalStyle(environment: environment, depth: depth + 1)
    }

    /// Resolves this style, in `environment`, to the paint that fills a shape with the given bounds.
    ///
    /// A style that never reaches a ``ResolvedShadingConvertible`` resolves to a clear color.
    func _resolveShading(in bounds: Rect3D, environment: EnvironmentValues)
        -> GraphicsContext.ResolvedShading
    {
        guard let terminal = _terminalStyle(environment: environment) else {
            assertionFailure("\(Self.self) does not resolve to a terminal style")
            return .color(Color.Resolved(colorSpace: .sRGBLinear, red: 0, green: 0, blue: 0, opacity: 0))
        }
        return terminal.resolvedShading(in: bounds)
    }
}
