//
// ShaderSource.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// Reads GLSL sources from folders of `.glsl` files.
///
/// A program folder holds `vertex.glsl`, `fragment.glsl` and, optionally, `geometry.glsl`. Built-in programs live in the
/// `Resources/Shaders/` folder of this module, and user programs live in the folder of a ``ShaderLibrary``.
enum ShaderSource {

    /// The sources of one program.
    struct Sources : Equatable, Sendable {
        let vertex: String
        let fragment: String
        let geometry: String?
    }

    /// The `Shaders/` folder inside this module's resources.
    static var builtInRoot: URL {
        (Bundle.module.resourceURL ?? Bundle.module.bundleURL).appendingPathComponent("Shaders", isDirectory: true)
    }

    /// Loads the sources of a built-in program.
    ///
    /// - Throws: `shaderSourceMissing(path)` with the path searched when the vertex or fragment file is missing.
    static func load(_ descriptor: ShaderProgramDescriptor) throws(RenderingError) -> (vertex: String, fragment: String, geometry: String?) {
        let sources = try load(folder: builtInRoot.appendingPathComponent(descriptor.path, isDirectory: true))
        return (sources.vertex, sources.fragment, sources.geometry)
    }

    /// Loads `vertex.glsl`, `fragment.glsl` and the optional `geometry.glsl` from `folder`.
    ///
    /// - Parameter defaultVertex: The vertex source to use when the folder has no `vertex.glsl`.
    /// - Throws: `shaderSourceMissing(path)` when the fragment file, or the vertex file without a default, is missing.
    static func load(folder: URL, defaultVertex: String? = nil) throws(RenderingError) -> Sources {
        let vertex: String
        if let source = read(folder.appendingPathComponent("vertex.glsl")) {
            vertex = source
        } else if let defaultVertex {
            vertex = defaultVertex
        } else {
            throw .shaderSourceMissing(folder.appendingPathComponent("vertex.glsl").path)
        }
        guard let fragment = read(folder.appendingPathComponent("fragment.glsl")) else {
            throw .shaderSourceMissing(folder.appendingPathComponent("fragment.glsl").path)
        }
        return Sources(vertex: vertex, fragment: fragment, geometry: read(folder.appendingPathComponent("geometry.glsl")))
    }

    private static func read(_ url: URL) -> String? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return String(decoding: data, as: UTF8.self)
    }
}
