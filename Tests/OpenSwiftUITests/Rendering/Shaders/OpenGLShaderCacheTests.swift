//
// OpenGLShaderCacheTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("GLShaderCache")
struct OpenGLShaderCacheTests {
    @Test func `two requests compile once`() throws {
        let driver = FakeGLProgramDriver()
        let cache = ShaderCache(driver: driver)

        let first = try cache.program(for: .color)
        let second = try cache.program(for: .color)

        #expect(first === second)
        #expect(driver.compiled.map(\.stage) == [.vertex, .fragment])
        #expect(driver.linkCalls == 1)
    }

    @Test func `different descriptors get different programs`() throws {
        let driver = FakeGLProgramDriver()
        let cache = ShaderCache(driver: driver)

        let color = try cache.program(for: .color)
        let linear = try cache.program(for: .linearGradient)

        #expect(color !== linear)
        #expect(color.identifier != linear.identifier)
        #expect(cache.programCount == 2)
    }

    @Test func `program sources come from the shader folder`() throws {
        let driver = FakeGLProgramDriver()
        let cache = ShaderCache(driver: driver)

        _ = try cache.program(for: .text)
        let expected = try ShaderSource.load(.text)

        #expect(driver.compiled.map(\.source) == [expected.vertex, expected.fragment])
    }

    @Test func `uniform locations are looked up once per name`() throws {
        let driver = FakeGLProgramDriver()
        let cache = ShaderCache(driver: driver)
        let program = try cache.program(for: .color)

        let first = program.uniformLocation(named: "uColor")
        let again = program.uniformLocation(named: "uColor")
        _ = program.uniformLocation(named: "uProjection")

        #expect(first == again)
        #expect(driver.uniformLookups == ["uColor", "uProjection"])
    }

    @Test func `missing uniform is cached as minus one`() throws {
        let driver = FakeGLProgramDriver()
        let program = try ShaderCache(driver: driver).program(for: .color)

        #expect(program.uniformLocation(named: "missingUniform") == -1)
        #expect(program.uniformLocation(named: "missingUniform") == -1)
        #expect(driver.uniformLookups.count == 1)
    }

    @Test func `use forwards the program id`() throws {
        let driver = FakeGLProgramDriver()
        let program = try ShaderCache(driver: driver).program(for: .color)

        program.use()

        #expect(driver.usedPrograms == [program.identifier])
    }

    @Test func `failing compile throws with the log and caches nothing`() {
        let driver = FakeGLProgramDriver()
        driver.failingStage = .fragment
        let cache = ShaderCache(driver: driver)

        #expect(throws: RenderingError.shaderCompilation("0:1: syntax error")) {
            try cache.program(for: .color)
        }
        #expect(cache.programCount == 0)
        #expect(driver.linkCalls == 0)
        #expect(driver.deletedShaders.count == 1, "The vertex shader that did compile is deleted")
    }

    @Test func `failing link throws with the log`() {
        let driver = FakeGLProgramDriver()
        driver.linkLog = "undefined varying"
        let cache = ShaderCache(driver: driver)

        #expect(throws: RenderingError.shaderLink("undefined varying")) {
            try cache.program(for: .color)
        }
        #expect(cache.programCount == 0)
    }

    @Test func `invalidate deletes every program`() throws {
        let driver = FakeGLProgramDriver()
        let cache = ShaderCache(driver: driver)
        let ids = try [cache.program(for: .color).identifier, cache.program(for: .image).identifier]

        cache.invalidate()

        #expect(Set(driver.deletedPrograms) == Set(ids))
        #expect(cache.programCount == 0)
    }

    @Test func `compiles again after invalidate`() throws {
        let driver = FakeGLProgramDriver()
        let cache = ShaderCache(driver: driver)

        _ = try cache.program(for: .color)
        cache.invalidate()
        _ = try cache.program(for: .color)

        #expect(driver.linkCalls == 2)
    }

    @Test func `user programs are keyed by function and usage`() throws {
        let driver = FakeGLProgramDriver()
        let cache = ShaderCache(driver: driver)
        let function = ShaderFunction(library: .init(data: .init()), name: "ripple")
        let sources = ShaderSource.Sources(vertex: "#version 330 core\n", fragment: "#version 330 core\n", geometry: nil)
        var loads = 0

        let a = try cache.program(for: function, usage: .shapeStyle) { loads += 1; return sources }
        let b = try cache.program(for: function, usage: .shapeStyle) { loads += 1; return sources }
        let c = try cache.program(for: function, usage: .colorEffect) { loads += 1; return sources }

        #expect(a === b)
        #expect(a !== c)
        #expect(loads == 2)
    }

    @Test func `geometry stage is compiled when present`() throws {
        let driver = FakeGLProgramDriver()
        let cache = ShaderCache(driver: driver)
        let function = ShaderFunction(library: .init(data: .init()), name: "g")
        let sources = ShaderSource.Sources(vertex: "v", fragment: "f", geometry: "g")

        _ = try cache.program(for: function, usage: .shapeStyle) { sources }

        #expect(driver.compiled.map(\.stage) == [.vertex, .fragment, .geometry])
    }
}
