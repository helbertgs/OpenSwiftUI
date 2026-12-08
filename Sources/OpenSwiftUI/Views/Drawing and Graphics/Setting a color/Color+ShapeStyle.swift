//
// Color+ShapeStyle.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension Color : ShapeStyle {
    // `Resolved` is the nested `Color.Resolved` struct, and `resolve(in:)` is defined in `Color.swift`.
}

extension Color.Resolved : ShapeStyle {

    /// A resolved color is already concrete, so it resolves to itself.
    public typealias Resolved = Color.Resolved

    public func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        self
    }
}

extension Color.Resolved : ResolvedShadingConvertible {

    func resolvedShading(in bounds: Rect3D) -> GraphicsContext.ResolvedShading {
        .color(self)
    }
}

extension ShapeStyle where Self == Color {

    /// A context-dependent red color suitable for use in UI elements.
    public static var red: Color { Color.red }

    /// A context-dependent orange color suitable for use in UI elements.
    public static var orange: Color { Color.orange }

    /// A context-dependent yellow color suitable for use in UI elements.
    public static var yellow: Color { Color.yellow }

    /// A context-dependent green color suitable for use in UI elements.
    public static var green: Color { Color.green }

    /// A context-dependent mint color suitable for use in UI elements.
    public static var mint: Color { Color.mint }

    /// A context-dependent teal color suitable for use in UI elements.
    public static var teal: Color { Color.teal }

    /// A context-dependent cyan color suitable for use in UI elements.
    public static var cyan: Color { Color.cyan }

    /// A context-dependent blue color suitable for use in UI elements.
    public static var blue: Color { Color.blue }

    /// A context-dependent indigo color suitable for use in UI elements.
    public static var indigo: Color { Color.indigo }

    /// A context-dependent purple color suitable for use in UI elements.
    public static var purple: Color { Color.purple }

    /// A context-dependent pink color suitable for use in UI elements.
    public static var pink: Color { Color.pink }

    /// A context-dependent brown color suitable for use in UI elements.
    public static var brown: Color { Color.brown }

    /// A white color suitable for use in UI elements.
    public static var white: Color { Color.white }

    /// A context-dependent gray color suitable for use in UI elements.
    public static var gray: Color { Color.gray }

    /// A black color suitable for use in UI elements.
    public static var black: Color { Color.black }

    /// A clear color suitable for use in UI elements.
    public static var clear: Color { Color.clear }
}
