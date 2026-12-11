//
// ShaderValueTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("ShaderValue")
struct ShaderValueTests {
    static let env = EnvironmentValues()

    static func shader(_ arguments: [Shader.Argument]) -> Shader {
        Shader(function: ShaderFunction(library: .default, name: "ripple"), arguments: arguments)
    }

    @Test func `equal function and arguments resolve to equal values`() {
        let a = Self.shader([.float(1), .float2(2, 3)]).resolve(in: Self.env)
        let b = Self.shader([.float(1), .float2(2, 3)]).resolve(in: Self.env)
        #expect(a == b)
        #expect(a.hashValue == b.hashValue)
        #expect(a != Self.shader([.float(2), .float2(2, 3)]).resolve(in: Self.env))
        #expect(a != Shader(function: ShaderFunction(library: .default, name: "other"), arguments: [.float(1), .float2(2, 3)]).resolve(in: Self.env))
    }

    @Test func `resolving needs no graphics context`() {
        // No GL context exists in this test, and none is needed: Shader.Resolved is a plain value.
        let resolved = Self.shader([.float(0.5)]).resolve(in: Self.env)
        #expect(resolved.arguments.count == 1)
        #expect(resolved.function.name == "ripple")
        #expect(resolved.resolve(in: Self.env) == resolved)
    }

    @Test func `arguments keep double precision`() {
        let precise = 0.1 + 0.2
        #expect(Shader.Argument.float(precise) == Shader.Argument.float(precise))
        #expect(Shader.Argument.float(0.30000000000000004) != Shader.Argument.float(0.3))
        #expect(Shader.Argument.float2(Point3D(x: 1, y: 2)) == Shader.Argument.float2(1.0, 2.0))
        #expect(Shader.Argument.float2(Size3D(width: 1, height: 2)) == Shader.Argument.float2(1.0, 2.0))
        #expect(Shader.Argument.floatArray([1, 2]) == Shader.Argument.floatArray([1, 2]))
    }

    @Test func `resolved shader is A terminal style`() {
        let bounds = Rect3D(x: 0, y: 0, width: 10, height: 10)
        let resolved = Self.shader([]).resolve(in: Self.env)
        #expect(resolved.resolvedShading(in: bounds) == .shader(resolved, bounds))
    }

    @Test func `options are carried`() {
        var shader = Self.shader([])
        #expect(!shader.dithersColor)
        shader.options = [.dithersColor]
        #expect(shader.resolve(in: Self.env).options == [.dithersColor])
    }
}
