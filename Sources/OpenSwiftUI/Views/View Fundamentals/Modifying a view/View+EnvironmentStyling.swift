//
// View+EnvironmentStyling.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

public extension View {
    /// Sets a style for foreground elements in this view and its descendants (text, shapes without a fill).
    ///
    /// The style is written to the environment, so a descendant that sets its own style wins.
    func foregroundStyle(_ style: some ShapeStyle) -> some View {
        environment(\.foregroundStyle, AnyShapeStyle(style))
    }

    /// Sets the color of foreground elements in this view and its descendants.
    ///
    /// Kept for parity with SwiftUI: it writes the same environment value as ``foregroundStyle(_:)``. `nil`
    /// resets it, so the default foreground (black) applies again.
    func foregroundColor(_ color: Color?) -> some View {
        environment(\.foregroundStyle, color.map { AnyShapeStyle($0) })
    }

    /// Sets the default font for text in this view and its descendants. `nil` resets it to the default.
    func font(_ font: Font?) -> some View {
        environment(\.font, font)
    }
}
