//
// FakeGLProgramDriver.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI

/// A program driver that records calls and needs no OpenGL context.
@MainActor
final class FakeGLProgramDriver: Rendering.OpenGL.ProgramDriver {
    var compiled: [(stage: ShaderStage, source: String)] = []
    var deletedShaders: [Int] = []
    var linkCalls = 0
    var uniformLookups: [String] = []
    var usedPrograms: [Int] = []
    var deletedPrograms: [Int] = []

    /// A stage whose compilation fails, with its log.
    var failingStage: ShaderStage?
    var compileLog = "0:1: syntax error"
    var linkLog: String?

    private var nextID = 1

    func compile(_ stage: ShaderStage, source: String) throws(RenderingError) -> Int {
        compiled.append((stage, source))
        if stage == failingStage {
            throw .shaderCompilation(compileLog)
        }
        defer { nextID += 1 }
        return nextID
    }

    func link(_ shaders: [Int]) throws(RenderingError) -> Int {
        linkCalls += 1
        if let linkLog {
            deletedShaders.append(contentsOf: shaders)
            throw .shaderLink(linkLog)
        }
        defer { nextID += 1 }
        return 100 + nextID
    }

    func deleteShader(_ shader: Int) {
        deletedShaders.append(shader)
    }

    func uniformLocation(program _: Int, name: String) -> Int {
        uniformLookups.append(name)
        return name.hasPrefix("missing") ? -1 : uniformLookups.count
    }

    func use(program: Int) {
        usedPrograms.append(program)
    }

    func delete(program: Int) {
        deletedPrograms.append(program)
    }

    var uploaded: [(location: Int, value: ShaderUniforms.Value)] = []

    func setUniform(_ value: ShaderUniforms.Value, at location: Int) {
        uploaded.append((location, value))
    }
}
