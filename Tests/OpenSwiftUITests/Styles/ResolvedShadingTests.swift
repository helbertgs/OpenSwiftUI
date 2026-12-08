//
// ResolvedShadingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

@Suite("ResolvedShading")
struct ResolvedShadingTests {
    static let env = EnvironmentValues()
    static let bounds = Rect3D(x: 0, y: 0, width: 100, height: 50)

    @Test func colorResolvesToItself() {
        let shading = Color.red._resolveShading(in: Self.bounds, environment: Self.env)
        #expect(shading == .color(Color.red.resolve(in: Self.env)))
        let resolved = Color.red.resolve(in: Self.env)
        #expect(resolved._resolveShading(in: Self.bounds, environment: Self.env) == .color(resolved))
    }

    @Test func anyShapeStyleMatchesTheWrappedStyle() {
        let erased = AnyShapeStyle(Color.red)
        #expect(erased._resolveShading(in: Self.bounds, environment: Self.env) == Color.red._resolveShading(in: Self.bounds, environment: Self.env))
        let gradient = LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing)
        #expect(AnyShapeStyle(gradient)._resolveShading(in: Self.bounds, environment: Self.env) == gradient._resolveShading(in: Self.bounds, environment: Self.env))
    }

    @Test func nestedAnyShapeStylesResolve() {
        let nested = AnyShapeStyle(AnyShapeStyle(AnyShapeStyle(Color.blue)))
        #expect(nested._resolveShading(in: Self.bounds, environment: Self.env) == Color.blue._resolveShading(in: Self.bounds, environment: Self.env))
        #expect(nested.resolve(in: Self.env).resolve(in: Self.env)._resolveShading(in: Self.bounds, environment: Self.env) == Color.blue._resolveShading(in: Self.bounds, environment: Self.env))
    }

    @Test func foregroundDefaultsToBlack() {
        let shading = ForegroundStyle()._resolveShading(in: Self.bounds, environment: Self.env)
        #expect(shading == .color(Color.black.resolve(in: Self.env)))
    }

    @Test func foregroundFollowsTheEnvironment() {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(Color.red)
        let shading = ForegroundStyle()._resolveShading(in: Self.bounds, environment: env)
        #expect(shading == .color(Color.red.resolve(in: env)))
        #expect(ForegroundStyle().resolve(in: env)._resolveShading(in: Self.bounds, environment: env) == shading)
    }

    @Test func foregroundCanHoldAGradient() {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom))
        guard case .gradient(_, let geometry, _) = ForegroundStyle()._resolveShading(in: Self.bounds, environment: env) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(geometry == .axial(Point3D(x: 50, y: 0), Point3D(x: 50, y: 50)))
    }

    @Test func foregroundSelfReferenceTerminatesWithoutACrash() {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(ForegroundStyle())
        #expect(ForegroundStyle()._terminalStyle(environment: env) == nil)
    }

    @Test func staticColorsWorkAsShapeStyles() {
        func style<S: ShapeStyle>(_ s: S) -> GraphicsContext.ResolvedShading {
            s._resolveShading(in: ResolvedShadingTests.bounds, environment: ResolvedShadingTests.env)
        }
        #expect(style(.red) == .color(Color.red.resolve(in: Self.env)))
        #expect(style(.clear) == .color(Color.clear.resolve(in: Self.env)))
        #expect(style(.foreground) == .color(Color.black.resolve(in: Self.env)))
    }
}
