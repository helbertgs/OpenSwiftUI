//
// ShaderLibraryTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("ShaderLibrary")
struct ShaderLibraryTests {
    static var fixtures: ShaderLibrary {
        ShaderLibrary(url: Bundle.module.resourceURL!.appendingPathComponent("Resources/Shaders", isDirectory: true))
    }

    // MARK: - Loading (US-098)

    @Test func `function loads its fragment and falls back to the color vertex shader`() throws {
        let sources = try Self.fixtures.ripple.resolveSources()

        #expect(sources.fragment.contains("uArg0"))
        #expect(try sources.vertex == (ShaderSource.load(.color)).vertex)
        #expect(sources.geometry == nil)
    }

    @Test func `optional vertex and geometry files are used when present`() throws {
        let sources = try Self.fixtures.staged.resolveSources()

        #expect(sources.vertex.contains("gl_Position"))
        #expect(try sources.vertex != (ShaderSource.load(.color)).vertex)
        #expect(sources.geometry?.contains("EmitVertex") == true)
    }

    @Test func `dynamic member returns A function without touching the files`() {
        let function = Self.fixtures.doesNotExist

        #expect(function.name == "doesNotExist")
        #expect(function.library == Self.fixtures)
    }

    @Test func `missing function is reported at resolve time`() {
        let function = Self.fixtures.doesNotExist

        do {
            _ = try function.resolveSources()
            Issue.record("Expected shaderSourceMissing")
        } catch {
            guard let path = error.missingShaderPath else {
                Issue.record("Unexpected error \(error)")
                return
            }
            #expect(path.hasSuffix("doesNotExist/fragment.glsl"))
        }
    }

    @Test func `default library is the shaders folder of the main bundle`() {
        let expected = (Bundle.main.resourceURL ?? Bundle.main.bundleURL).appendingPathComponent("Shaders", isDirectory: true)

        #expect(ShaderLibrary.default == ShaderLibrary(url: expected))
        #expect(ShaderLibrary.bundle(.main) == ShaderLibrary.default)
    }

    @Test func `static dynamic member uses the default library`() {
        let function = ShaderLibrary.anything

        #expect(function.library == .default)
        #expect(function.name == "anything")
    }

    @Test func `data library does not crash and reports unsupported when used`() {
        let library = ShaderLibrary(data: Data([1, 2, 3]))
        let function = library.main

        #expect(throws: RenderingError.self) {
            try function.resolveSources()
        }
    }

    @Test func `cache loads user shaders through the library`() throws {
        let driver = FakeGLProgramDriver()
        let cache = ShaderCache(driver: driver)

        let program = try cache.program(for: Self.fixtures.ripple, usage: .shapeStyle)
        let again = try cache.program(for: Self.fixtures.ripple, usage: .shapeStyle)

        #expect(program === again)
        #expect(driver.compiled.count == 2)
        #expect(throws: RenderingError.self) {
            try cache.program(for: Self.fixtures.nope, usage: .shapeStyle)
        }
    }

    // MARK: - Arguments (US-099)

    @Test func `call syntax builds A shader`() {
        let shader = Self.fixtures.ripple(.float(1), .color(.red))

        #expect(shader.function.name == "ripple")
        #expect(shader.arguments.count == 2)
    }

    @Test func `two arguments give float and premultiplied linear vec 4`() {
        let pureRed = Color(.sRGB, red: 1, green: 0, blue: 0)
        let shader = Self.fixtures.ripple(.float(2), .color(pureRed.opacity(0.5)))
        let resolved = shader.resolve(in: EnvironmentValues())

        let uniforms = ShaderUniforms.make(for: resolved, bounds: Rect3D(x: 1, y: 2, width: 30, height: 40))

        let linearRed = pureRed.resolve(in: EnvironmentValues()).linearRed
        #expect(uniforms["uArg0"] == .float(2))
        #expect(uniforms["uArg1"] == .vec4(linearRed * 0.5, 0, 0, 0.5))
        #expect(uniforms["uBounds"] == .vec4(1, 2, 30, 40))
        #expect(uniforms["uTime"] == nil)
    }

    @Test func `vector arguments bind to their positional name`() {
        let shader = Self.fixtures.f(.float2(1, 2), .float3(3, 4, 5), .float4(6, 7, 8, 9), .floatArray([1, 2]), .boundingRect)
        let uniforms = ShaderUniforms.make(for: shader.resolve(in: EnvironmentValues()), bounds: Rect3D(x: 0, y: 0, width: 10, height: 20))

        #expect(uniforms["uArg0"] == .vec2(1, 2))
        #expect(uniforms["uArg1"] == .vec3(3, 4, 5))
        #expect(uniforms["uArg2"] == .vec4(6, 7, 8, 9))
        #expect(uniforms["uArg3"] == .floatArray([1, 2]))
        #expect(uniforms["uArg4"] == .vec4(0, 0, 10, 20))
    }

    @Test func `color array is A premultiplied vec 4 array`() {
        let pureBlue = Color(.sRGB, red: 0, green: 0, blue: 1)
        let shader = Self.fixtures.f(.colorArray([pureBlue, pureBlue.opacity(0.5)]))
        let uniforms = ShaderUniforms.make(for: shader.resolve(in: EnvironmentValues()), bounds: .zero)

        guard case let .vec4Array(values)? = uniforms["uArg0"] else {
            Issue.record("uArg0 missing")
            return
        }
        #expect(values.count == 8)
        #expect(values[3] == 1)
        #expect(abs(values[6] - values[2] * 0.5) < 1e-12)
        #expect(values[7] == 0.5)
    }

    @Test func `image arguments take successive texture units`() {
        let image = Image(decorative: "a", bundle: nil)
        let shader = Self.fixtures.f(.image(image), .float(1), .image(image))
        let uniforms = ShaderUniforms.make(for: shader.resolve(in: EnvironmentValues()), bounds: .zero)

        #expect(uniforms["uArg0"] == .sampler(0))
        #expect(uniforms["uArg1"] == .float(1))
        #expect(uniforms["uArg2"] == .sampler(1))
    }

    @Test func `resolving A shader resolves its color arguments`() {
        let shader = Self.fixtures.f(.color(.red), .float(1))

        let resolved = shader.resolve(in: EnvironmentValues())

        #expect(resolved.arguments[0] == Shader.Argument(storage: .resolvedColor(Color.red.resolve(in: EnvironmentValues()))))
        #expect(resolved.arguments[1] == .float(1))
    }
}
