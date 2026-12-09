//
// ShaderCache.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// A linked OpenGL program that remembers the location of each uniform it was asked about.
@MainActor
final class GLProgram {

    /// The OpenGL program id.
    let identifier: Int

    private let driver: any GLProgramDriver
    private var uniformLocations: [String: Int] = [:]

    fileprivate init(identifier: Int, driver: any GLProgramDriver) {
        self.identifier = identifier
        self.driver = driver
    }

    /// Makes this program current.
    func use() {
        driver.use(program: identifier)
    }

    /// The location of the uniform `name`, or `-1` when the program does not use it. The driver is asked once per name.
    func uniformLocation(named name: String) -> Int {
        if let location = uniformLocations[name] {
            return location
        }
        let location = driver.uniformLocation(program: identifier, name: name)
        uniformLocations[name] = location
        return location
    }

    /// Makes this program current and uploads `uniforms`. Names the program does not use are skipped.
    func apply(_ uniforms: ShaderUniforms) {
        use()
        for entry in uniforms.entries {
            let location = uniformLocation(named: entry.name)
            if location >= 0 {
                driver.setUniform(entry.value, at: location)
            }
        }
    }
}

/// Compiles and links each shader program once per OpenGL context, and deletes every program when the context goes away.
///
/// Built-in programs are keyed by their ``ShaderProgramDescriptor``. User programs are keyed by the shader function and
/// the ``Shader/UsageType`` it is used as. One cache belongs to one context. Call ``invalidate()`` before that context is destroyed.
@MainActor
final class ShaderCache {

    /// What identifies a cached program.
    enum Key : Hashable, Sendable {
        case builtIn(ShaderProgramDescriptor)
        case user(ShaderFunction, Shader.UsageType)
    }

    private let driver: any GLProgramDriver
    private var programs: [Key: GLProgram] = [:]

    /// How many programs the cache holds.
    var programCount: Int { programs.count }

    init(driver: any GLProgramDriver = GLSystemProgramDriver()) {
        self.driver = driver
    }

    isolated deinit {
        invalidate()
    }

    /// The program for a built-in descriptor. It is compiled and linked on first use.
    ///
    /// - Throws: `shaderSourceMissing`, `shaderCompilation` or `shaderLink`.
    func program(for descriptor: ShaderProgramDescriptor) throws(RenderingError) -> GLProgram {
        let key = Key.builtIn(descriptor)
        if let program = programs[key] {
            return program
        }
        let sources = try ShaderSource.load(descriptor)
        let program = try build(ShaderSource.Sources(vertex: sources.vertex, fragment: sources.fragment, geometry: sources.geometry))
        programs[key] = program
        return program
    }

    /// The program for a user shader function used as `usage`. It is compiled and linked on first use.
    ///
    /// - Parameter sources: The GLSL of the function. It is read only when the program is not cached yet.
    /// - Throws: Whatever `sources` throws, or `shaderCompilation` or `shaderLink`.
    func program(
        for function: ShaderFunction,
        usage: Shader.UsageType,
        sources: () throws(RenderingError) -> ShaderSource.Sources
    ) throws(RenderingError) -> GLProgram {
        let key = Key.user(function, usage)
        if let program = programs[key] {
            return program
        }
        let program = try build(try sources())
        programs[key] = program
        return program
    }

    /// The program for a user shader function used as `usage`, reading its GLSL from the function's library on first use.
    ///
    /// - Throws: `shaderSourceMissing` when the function is not in its library, `unsupported` for a library made from data,
    ///   or `shaderCompilation` or `shaderLink`.
    func program(for function: ShaderFunction, usage: Shader.UsageType) throws(RenderingError) -> GLProgram {
        try program(for: function, usage: usage) { () throws(RenderingError) in try function.resolveSources() }
    }

    /// Deletes every program. The cache can be used again afterwards, and compiles from scratch.
    func invalidate() {
        for program in programs.values {
            driver.delete(program: program.identifier)
        }
        programs.removeAll()
    }

    private func build(_ sources: ShaderSource.Sources) throws(RenderingError) -> GLProgram {
        var shaders: [Int] = []
        do throws(RenderingError) {
            shaders.append(try driver.compile(.vertex, source: sources.vertex))
            shaders.append(try driver.compile(.fragment, source: sources.fragment))
            if let geometry = sources.geometry {
                shaders.append(try driver.compile(.geometry, source: geometry))
            }
        } catch {
            shaders.forEach { driver.deleteShader($0) }
            throw error
        }
        return GLProgram(identifier: try driver.link(shaders), driver: driver)
    }
}
