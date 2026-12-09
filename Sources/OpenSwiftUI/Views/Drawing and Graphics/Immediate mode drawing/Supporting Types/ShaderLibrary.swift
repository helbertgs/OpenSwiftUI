//
// ShaderLibrary.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 22, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A folder of GLSL shader functions.
///
/// Each function is a subfolder named after it. A function called `ripple` loads `ripple/fragment.glsl`. The optional
/// `ripple/vertex.glsl` and `ripple/geometry.glsl` are used when present. Without a vertex file, the vertex shader of
/// the built-in `ShapeStyle/Color` program is used. It reads `layout(location = 0) in vec2 aPosition`, applies `uProjection`,
/// and passes the device-space position to the fragment shader as `out vec2 vPosition`.
///
///     Shaders/
///     └── ripple/
///         └── fragment.glsl
///
///     Circle().fill(ShaderLibrary.default.ripple(.float(1), .color(.red)))
///
/// Every shader starts with `#version 330 core`. The positional arguments bind to the uniforms `uArg0`, `uArg1` and so on, in order.
///
/// Uniforms that the framework sets, and that a shader may read:
///
/// - `uProjection` (`mat4`): maps device pixels to clip space.
/// - `uBounds` (`vec4`): the bounds `(x, y, width, height)` of the filled content.
/// - `uTime` (`float`): reserved. It is not set yet.
@dynamicMemberLookup
public struct ShaderLibrary : Equatable, Hashable, Sendable, SendableMetatype {

    /// Where the functions come from.
    enum Storage : Equatable, Hashable, Sendable {
        /// A folder with one subfolder per function.
        case directory(URL)
        /// One source in memory. Its meaning is still open, so it renders as an error.
        case data(Data)
    }

    let storage: Storage

    /// Creates a shader library from the folder at `url`. The folder holds one subfolder per shader function.
    public init(url: URL) {
        self.storage = .directory(url)
    }

    /// Creates a shader library from `data`.
    ///
    /// The meaning of a single in-memory source is not settled yet. A library made this way is accepted, and drawing with
    /// one of its functions reports an `unsupported` error.
    public init(data: Data) {
        self.storage = .data(data)
    }

    /// The default shader library of the main (i.e. app) bundle: its `Shaders/` folder.
    public static var `default`: ShaderLibrary {
        bundle(.main)
    }

    @available(*, unavailable)
    public static var system: ShaderLibrary {
        .init(data: .init())
    }

    /// Returns the default shader library of the specified bundle: its `Shaders/` folder.
    public static func bundle(_ bundle: Bundle) -> ShaderLibrary {
        .init(url: (bundle.resourceURL ?? bundle.bundleURL).appendingPathComponent("Shaders", isDirectory: true))
    }

    /// Returns a new shader function representing the GLSL
    /// shader called `name` in the default shader library.
    ///
    /// Typically this subscript is used implicitly via the dynamic
    /// member syntax, for example:
    ///
    ///    let fn = ShaderLibrary.myShader
    ///
    /// which creates a reference to the GLSL shader called
    /// `myShader()`.
    public static subscript(dynamicMember name: String) -> ShaderFunction {
        .init(
            library: .default,
            name: name
        )
    }

    /// Returns a new shader function representing the GLSL
    /// Shader in the library called `name`.
    ///
    /// Typically this subscript is used implicitly via the dynamic
    /// member syntax, for example:
    ///
    ///    let fn = ShaderLibrary.default.myShader
    ///
    /// which creates a reference to the GLSL shader called
    /// `myShader()`. The function is looked up when it is used to draw, not here.
    public subscript(dynamicMember name: String) -> ShaderFunction {
        .init(
            library: self,
            name: name
        )
    }

    /// Reads the GLSL of the function `name`.
    ///
    /// - Throws: `shaderSourceMissing(path)` when the function has no `fragment.glsl`; `unsupported` for a library made from data.
    func sources(forFunction name: String) throws(RenderingError) -> ShaderSource.Sources {
        switch storage {
        case .data:
            throw .unsupported("ShaderLibrary(data:) is not supported yet")
        case .directory(let url):
            let defaultVertex = try ShaderSource.load(.color).vertex
            return try ShaderSource.load(folder: url.appendingPathComponent(name, isDirectory: true), defaultVertex: defaultVertex)
        }
    }
}
