//
// ImageDrawing.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial

/// How an image is drawn into its destination. Both backends read this one value.
struct ImageDrawing: Equatable, Sendable {
    /// Where the image goes, in the item's local space.
    var destination: Rect3D

    /// How pixels are sampled when the image is scaled.
    var interpolation: Image.Interpolation = .medium

    /// Whether the edges of the image are anti-aliased when it is transformed.
    var isAntialiased: Bool = true

    /// Whether the image stretches (with nine-slice insets) or tiles.
    var resizingMode: Image.ResizingMode = .stretch

    /// Pixels (in points) at each edge that do not stretch, in `.stretch` mode.
    var capInsets: EdgeInsets = .init()

    /// Whether only the alpha of the image is used, with `tint` as its color.
    var isTemplate: Bool = false

    /// The color of a template image: the foreground style of the environment.
    var tint: GraphicsContext.ResolvedShading?
}

extension Image {
    /// The drawing options that the modifiers on an image set.
    struct DrawingOptions: Equatable, Sendable {
        var interpolation: Image.Interpolation = .medium
        var isAntialiased = true
        var resizingMode: Image.ResizingMode = .stretch
        var capInsets = EdgeInsets()
        var isTemplate = false
    }

    /// Reads the modifiers around an image. The outermost modifier of each kind wins.
    static func drawingOptions(from modifiers: [any ImageProviderModifier]) -> DrawingOptions {
        var options = DrawingOptions()
        for modifier in modifiers.reversed() { // innermost first, so outer ones overwrite
            switch modifier {
            case let m as InterpolationProvider: options.interpolation = m.interpolation
            case let m as AntialiasedProvider: options.isAntialiased = m.isAntialiased
            case let m as ResizableProvider:
                options.resizingMode = m.resizingMode
                options.capInsets = m.capInsets
            case let m as RenderingModeProvider: options.isTemplate = m.mode == .template
            default: break
            }
        }
        return options
    }
}

extension Image.Resolved {
    /// The drawing description for `destination`. A template image gets the foreground style of `environment` as its tint.
    func drawing(in destination: Rect3D, environment: EnvironmentValues) -> ImageDrawing {
        ImageDrawing(
            destination: destination,
            interpolation: options.interpolation,
            isAntialiased: options.isAntialiased,
            resizingMode: options.resizingMode,
            capInsets: options.capInsets,
            isTemplate: options.isTemplate,
            tint: options.isTemplate
                ? GraphicsContext.Shading.foreground.resolved(in: destination, environment: environment)
                : nil,
        )
    }
}
