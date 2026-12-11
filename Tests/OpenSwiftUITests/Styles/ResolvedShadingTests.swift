//
// ResolvedShadingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("ResolvedShading")
struct ResolvedShadingTests {
    static let env = EnvironmentValues()
    static let bounds = Rect3D(x: 0, y: 0, width: 100, height: 50)

    @Test func `color resolves to itself`() {
        let shading = Color.red._resolveShading(in: Self.bounds, environment: Self.env)
        #expect(shading == .color(Color.red.resolve(in: Self.env)))
        let resolved = Color.red.resolve(in: Self.env)
        #expect(resolved._resolveShading(in: Self.bounds, environment: Self.env) == .color(resolved))
    }

    @Test func `any shape style matches the wrapped style`() {
        let erased = AnyShapeStyle(Color.red)
        #expect(erased._resolveShading(in: Self.bounds, environment: Self.env) == Color.red._resolveShading(in: Self.bounds, environment: Self.env))
        let gradient = LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing)
        #expect(AnyShapeStyle(gradient)._resolveShading(in: Self.bounds, environment: Self.env) == gradient._resolveShading(in: Self.bounds, environment: Self.env))
    }

    @Test func `nested any shape styles resolve`() {
        let nested = AnyShapeStyle(AnyShapeStyle(AnyShapeStyle(Color.blue)))
        #expect(nested._resolveShading(in: Self.bounds, environment: Self.env) == Color.blue._resolveShading(in: Self.bounds, environment: Self.env))
        #expect(nested.resolve(in: Self.env).resolve(in: Self.env)._resolveShading(in: Self.bounds, environment: Self.env) == Color.blue._resolveShading(in: Self.bounds, environment: Self.env))
    }

    @Test func `foreground defaults to black`() {
        let shading = ForegroundStyle()._resolveShading(in: Self.bounds, environment: Self.env)
        #expect(shading == .color(Color.black.resolve(in: Self.env)))
    }

    @Test func `foreground follows the environment`() {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(Color.red)
        let shading = ForegroundStyle()._resolveShading(in: Self.bounds, environment: env)
        #expect(shading == .color(Color.red.resolve(in: env)))
        #expect(ForegroundStyle().resolve(in: env)._resolveShading(in: Self.bounds, environment: env) == shading)
    }

    @Test func `foreground can hold A gradient`() {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom))
        guard case let .gradient(_, geometry, _) = ForegroundStyle()._resolveShading(in: Self.bounds, environment: env) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(geometry == .axial(Point3D(x: 50, y: 0), Point3D(x: 50, y: 50)))
    }

    @Test func `foreground self reference terminates without A crash`() {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(ForegroundStyle())
        #expect(ForegroundStyle()._terminalStyle(environment: env) == nil)
    }

    @Test func `static colors work as shape styles`() {
        func style(_ s: some ShapeStyle) -> GraphicsContext.ResolvedShading {
            s._resolveShading(in: ResolvedShadingTests.bounds, environment: ResolvedShadingTests.env)
        }
        #expect(style(.red) == .color(Color.red.resolve(in: Self.env)))
        #expect(style(.clear) == .color(Color.clear.resolve(in: Self.env)))
        #expect(style(.foreground) == .color(Color.black.resolve(in: Self.env)))
    }
}
