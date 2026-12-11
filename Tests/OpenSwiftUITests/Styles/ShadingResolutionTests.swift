//
// ShadingResolutionTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("ShadingResolution")
struct ShadingResolutionTests {
    static let env = EnvironmentValues()
    static let bounds = Rect3D(x: 0, y: 0, width: 100, height: 50)

    static func resolved(_ shading: GraphicsContext.Shading, environment: EnvironmentValues = env) -> GraphicsContext.ResolvedShading {
        shading.resolved(in: bounds, environment: environment)
    }

    @Test func colors() {
        let red = Color.red.resolve(in: Self.env)
        #expect(Self.resolved(.color(.red)) == .color(red))
        #expect(Self.resolved(.color(.sRGB, red: 1, green: 0, blue: 0, opacity: 0.5)) == .color(Color(.sRGB, red: 1, green: 0, blue: 0, opacity: 0.5).resolve(in: Self.env)))
        #expect(Self.resolved(.color(.sRGBLinear, white: 0.5, opacity: 0.25)) == .color(Color(.sRGBLinear, white: 0.5, opacity: 0.25).resolve(in: Self.env)))
    }

    @Test func `style and foreground`() {
        #expect(Self.resolved(.style(Color.blue)) == .color(Color.blue.resolve(in: Self.env)))
        #expect(Self.resolved(.foreground) == .color(Color.black.resolve(in: Self.env)))
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(Color.green)
        #expect(Self.resolved(.foreground, environment: env) == .color(Color.green.resolve(in: env)))
        #expect(Self.resolved(.style(.foreground), environment: env) == .color(Color.green.resolve(in: env)))
    }

    @Test func `linear gradient`() {
        let gradient = Gradient(colors: [.red, .blue])
        let shading = GraphicsContext.Shading.linearGradient(gradient, startPoint: Point3D(x: 0, y: 0), endPoint: Point3D(x: 10, y: 0), options: .mirror)
        #expect(Self.resolved(shading) == .gradient(ResolvedGradient(gradient, options: .mirror, in: Self.env), .axial(Point3D(x: 0, y: 0), Point3D(x: 10, y: 0)), .mirror))
    }

    @Test func `radial gradient`() {
        let gradient = Gradient(colors: [.red, .blue])
        let shading = GraphicsContext.Shading.radialGradient(gradient, center: Point3D(x: 5, y: 5), startRadius: 1, endRadius: 9)
        #expect(Self.resolved(shading) == .gradient(ResolvedGradient(gradient, in: Self.env), .radial(Point3D(x: 5, y: 5), 1, 9), []))
    }

    @Test func `conic gradient`() {
        let gradient = Gradient(colors: [.red, .blue])
        let shading = GraphicsContext.Shading.conicGradient(gradient, center: Point3D(x: 5, y: 5), angle: Angle2D(degrees: 45), options: .linearColor)
        let expected = GraphicsContext.ResolvedShading.gradient(ResolvedGradient(gradient, options: .linearColor, in: Self.env), .conic(Point3D(x: 5, y: 5), Angle2D(degrees: 45).radians), .linearColor)
        #expect(Self.resolved(shading) == expected)
        guard case let .gradient(g, _, _) = Self.resolved(shading) else { return }
        #expect(g.interpolatesInLinearLight)
    }

    @Test func `palette becomes levels`() {
        let palette = GraphicsContext.Shading.palette([.color(.red), .color(.green), .foreground])
        #expect(Self.resolved(palette) == .levels([
            .color(Color.red.resolve(in: Self.env)),
            .color(Color.green.resolve(in: Self.env)),
            .color(Color.black.resolve(in: Self.env)),
        ]))
    }

    @Test func `shader uses the bounds when none are given`() {
        let shader = Shader(function: ShaderFunction(library: .default, name: "fx"), arguments: [.float(1)])
        #expect(Self.resolved(.shader(shader)) == .shader(shader.resolve(in: Self.env), Self.bounds))
        let own = Rect3D(x: 1, y: 2, width: 3, height: 4)
        #expect(Self.resolved(.shader(shader, bounds: own)) == .shader(shader.resolve(in: Self.env), own))
        #expect(Self.resolved(.style(shader)) == .shader(shader.resolve(in: Self.env), Self.bounds))
    }

    @Test func `swift UI style gradient factories flow through style`() {
        let style = LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing)
        guard case let .gradient(_, geometry, _) = Self.resolved(.style(style)) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(geometry == .axial(Point3D(x: 0, y: 25), Point3D(x: 100, y: 25)))
    }

    @Test func `already resolved shading is returned as is`() {
        let fixed = GraphicsContext.ResolvedShading.color(Color.red.resolve(in: Self.env))
        #expect(Self.resolved(GraphicsContext.Shading(storage: .resolved(fixed))) == fixed)
    }

    @Test func `context resolve fixes the environment only`() {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(Color.red)
        let context = GraphicsContext(storage: GraphicsContext.Storage(), environment: env, size: Size3D(width: 100, height: 50))
        let resolved = context.resolve(.foreground)
        // The resolved shading no longer needs the environment.
        #expect(resolved.resolved(in: Self.bounds, environment: EnvironmentValues()) == .color(Color.red.resolve(in: env)))
        let gradient = context.resolve(.style(LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom)))
        guard case let .gradient(_, geometry, _) = gradient.resolved(in: Self.bounds, environment: EnvironmentValues()) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(geometry == .axial(Point3D(x: 50, y: 0), Point3D(x: 50, y: 50))) // still follows the bounds
        let color = context.resolve(.color(.blue))
        #expect(color.resolved(in: Self.bounds, environment: EnvironmentValues()) == .color(Color.blue.resolve(in: env)))
        let absolute = context.resolve(.linearGradient(Gradient(colors: [.red]), startPoint: .zero, endPoint: Point3D(x: 4, y: 4)))
        #expect(absolute.resolved(in: Self.bounds, environment: env) == Self.resolved(.linearGradient(Gradient(colors: [.red]), startPoint: .zero, endPoint: Point3D(x: 4, y: 4)), environment: env))
    }
}
