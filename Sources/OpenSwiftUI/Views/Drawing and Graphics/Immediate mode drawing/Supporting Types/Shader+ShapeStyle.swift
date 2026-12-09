//
// Shader+ShapeStyle.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 02, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension Shader : ShapeStyle {

    /// Resolves the shader to a pure value. Nothing is compiled here: programs are built later, by the renderer that draws it.
    public func resolve(in environment: EnvironmentValues) -> Resolved {
        Resolved(function: function, arguments: arguments.map { $0.resolved(in: environment) }, options: options)
    }

    /// A shader whose function, arguments and options are fixed.
    ///
    /// It holds no OpenGL id, so it is a plain `Sendable` value that compares by content.
    public struct Resolved : Equatable, Hashable, Sendable, ShapeStyle {

        // MARK: - Getting the characteristics of the Shader

        /// The function to run.
        let function: ShaderFunction

        /// The values bound to the function's parameters.
        let arguments: [Shader.Argument]

        /// The options that change how the shader is applied.
        let options: [Shader.Option]

        /// How far, in points, the shader may sample outside the pixel it shades.
        let maxSampleOffset: Size3D

        // MARK: - Creating a shader

        init(function: ShaderFunction, arguments: [Shader.Argument], options: [Shader.Option] = [], maxSampleOffset: Size3D = .zero) {
            self.function = function
            self.arguments = arguments
            self.options = options
            self.maxSampleOffset = maxSampleOffset
        }

        /// A resolved shader is already concrete, so it resolves to itself.
        public func resolve(in environment: EnvironmentValues) -> Shader.Resolved {
            self
        }
    }
}

extension Shader.Resolved : ResolvedShadingConvertible {

    func resolvedShading(in bounds: Rect3D) -> GraphicsContext.ResolvedShading {
        .shader(self, bounds)
    }
}
