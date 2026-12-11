//
// ShaderUniformBindingTests.swift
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
@Suite("ShaderUniformBinding")
struct ShaderUniformBindingTests {
    static let bounds = Rect3D(x: 0, y: 0, width: 100, height: 50)

    static func make(_ shading: GraphicsContext.ResolvedShading, transform: AffineTransform3D = .identity) throws -> (ShaderProgramDescriptor, ShaderUniforms) {
        try ShaderUniforms.make(for: shading, bounds: bounds, transform: transform)
    }

    static func twoStops(linear: Bool = false) -> ResolvedGradient {
        let red = Color.red.resolve(in: EnvironmentValues())
        let blue = Color.blue.resolve(in: EnvironmentValues())
        return ResolvedGradient(stops: [.init(location: 0, color: red), .init(location: 1, color: blue)], interpolatesInLinearLight: linear)
    }

    @Test func `red at half opacity is premultiplied linear`() throws {
        let pureRed = Color(.sRGB, red: 1, green: 0, blue: 0)
        let red = pureRed.opacity(0.5).resolve(in: EnvironmentValues())

        let (descriptor, uniforms) = try Self.make(.color(red))

        #expect(descriptor == .color)
        let linearRed = pureRed.resolve(in: EnvironmentValues()).linearRed
        #expect(uniforms["uColor"] == .vec4(linearRed * 0.5, 0, 0, 0.5))
    }

    @Test func `levels use the first level`() throws {
        let red = Color.red.resolve(in: EnvironmentValues())
        let blue = Color.blue.resolve(in: EnvironmentValues())

        let (descriptor, uniforms) = try Self.make(.levels([.color(red), .color(blue)]))

        #expect(descriptor == .color)
        #expect(uniforms["uColor"] == .premultiplied(red))
    }

    @Test func `axial gradient gives stops spread and device points`() throws {
        let transform = AffineTransform3D.scale(x: 2, y: 2).concatenating(.translation(x: 10, y: 0))
        let geometry = GraphicsContext.GradientGeometry.axial(Point3D(x: 0, y: 0), Point3D(x: 50, y: 0))

        let (descriptor, uniforms) = try Self.make(.gradient(Self.twoStops(), geometry, [.mirror]), transform: transform)

        #expect(descriptor == .linearGradient)
        #expect(uniforms["uStopCount"] == .int(2))
        #expect(uniforms["uSpread"] == .int(2))
        #expect(uniforms["uLinearColor"] == .int(0))
        #expect(uniforms["uStart"] == .vec2(10, 0))
        #expect(uniforms["uEnd"] == .vec2(110, 0))
        #expect(uniforms["uLocations"] == .floatArray([0, 1]))
    }

    @Test func `spread modes`() throws {
        let geometry = GraphicsContext.GradientGeometry.axial(.zero, Point3D(x: 1, y: 0))
        for (options, expected) in [(GraphicsContext.GradientOptions([]), 0), ([.repeat], 1), ([.mirror], 2), ([.repeat, .mirror], 1)] {
            let (_, uniforms) = try Self.make(.gradient(Self.twoStops(), geometry, options))
            #expect(uniforms["uSpread"] == .int(expected))
        }
    }

    @Test func `stop colors are encoded unless interpolating in linear light`() throws {
        let geometry = GraphicsContext.GradientGeometry.axial(.zero, Point3D(x: 1, y: 0))
        let red = Color.red.resolve(in: EnvironmentValues())

        let (_, encoded) = try Self.make(.gradient(Self.twoStops(), geometry, []))
        let (_, linear) = try Self.make(.gradient(Self.twoStops(linear: true), geometry, [.linearColor]))

        guard case let .vec4Array(encodedColors)? = encoded["uColors"], case let .vec4Array(linearColors)? = linear["uColors"] else {
            Issue.record("uColors missing")
            return
        }
        #expect(Array(encodedColors.prefix(4)) == [red.red, red.green, red.blue, red.opacity])
        #expect(Array(linearColors.prefix(4)) == [red.linearRed, red.linearGreen, red.linearBlue, red.opacity])
        #expect(linear["uLinearColor"] == .int(1))
    }

    @Test func `radial radii scale with the transform`() throws {
        let geometry = GraphicsContext.GradientGeometry.radial(Point3D(x: 5, y: 5), 1, 10)

        let (descriptor, uniforms) = try Self.make(.gradient(Self.twoStops(), geometry, []), transform: .scale(x: 3, y: 3))

        #expect(descriptor == .radialGradient)
        #expect(uniforms["uStartCenter"] == .vec2(15, 15))
        #expect(uniforms["uEndCenter"] == .vec2(15, 15))
        guard case let .float(start)? = uniforms["uStartRadius"], case let .float(end)? = uniforms["uEndRadius"] else {
            Issue.record("radii missing")
            return
        }
        #expect(abs(start - 3) < 1e-12)
        #expect(abs(end - 30) < 1e-12)
    }

    @Test func `two point radial keeps both centers`() throws {
        let geometry = GraphicsContext.GradientGeometry.radial2(Point3D(x: 0, y: 0), 2, Point3D(x: 10, y: 0), 4)

        let (descriptor, uniforms) = try Self.make(.gradient(Self.twoStops(), geometry, []))

        #expect(descriptor == .radialGradient)
        #expect(uniforms["uStartCenter"] == .vec2(0, 0))
        #expect(uniforms["uEndCenter"] == .vec2(10, 0))
    }

    @Test func `conic and angular use the angular program`() throws {
        let center = Point3D(x: 1, y: 2)
        let (conic, conicUniforms) = try Self.make(.gradient(Self.twoStops(), .conic(center, 0.5), []))
        let (angular, angularUniforms) = try Self.make(.gradient(Self.twoStops(), .angular(center, .radians(0.25), .radians(1)), []))

        #expect(conic == .angularGradient)
        #expect(conicUniforms["uIsConic"] == .int(1))
        #expect(conicUniforms["uStartAngle"] == .float(0.5))
        #expect(angular == .angularGradient)
        #expect(angularUniforms["uIsConic"] == .int(0))
        #expect(angularUniforms["uStartAngle"] == .float(0.25))
        #expect(angularUniforms["uEndAngle"] == .float(1))
    }

    @Test func `angular start angle follows the transform rotation`() throws {
        let (_, uniforms) = try Self.make(.gradient(Self.twoStops(), .conic(.zero, 0), []), transform: .rotation(.radians(0.5)))

        guard case let .float(angle)? = uniforms["uStartAngle"] else {
            Issue.record("uStartAngle missing")
            return
        }
        #expect(abs(angle - 0.5) < 1e-12)
    }

    @Test func `elliptical maps device space to the unit ellipse`() throws {
        let rect = Rect3D(x: 10, y: 20, width: 100, height: 50)

        let (descriptor, uniforms) = try Self.make(.gradient(Self.twoStops(), .elliptical(rect, 0, 0.5), []))

        #expect(descriptor == .ellipticalGradient)
        guard case let .mat3(m)? = uniforms["uGradientTransform"] else {
            Issue.record("uGradientTransform missing")
            return
        }
        // The rect center (60, 45) maps to the origin and its right edge (110, 45) to (0.5, 0).
        func map(_ x: Double, _ y: Double) -> (Double, Double) {
            (m[0] * x + m[3] * y + m[6], m[1] * x + m[4] * y + m[7])
        }
        #expect(map(60, 45).0 == 0 && map(60, 45).1 == 0)
        #expect(abs(map(110, 45).0 - 0.5) < 1e-12)
        #expect(uniforms["uEndRadius"] == .float(0.5))
    }

    @Test func `tiled image uses the image paint program`() throws {
        let image = GraphicsImage(width: 4, height: 2, pixels: [UInt8](repeating: 255, count: 4 * 2 * 4))
        let source = Rect3D(x: 0, y: 0, width: 1, height: 1)

        let (descriptor, uniforms) = try Self.make(.tiledImage(image, origin: Point3D(x: 8, y: 0), sourceRect: source, scale: 1))

        #expect(descriptor == .imagePaint)
        #expect(uniforms["uImage"] == .sampler(0))
        #expect(uniforms["uOpacity"] == .float(1))
        #expect(uniforms["uSourceRect"] == .vec4(0, 0, 1, 1))
        guard case let .mat3(m)? = uniforms["uTextureTransform"] else {
            Issue.record("uTextureTransform missing")
            return
        }
        // One tile is 4 x 2 points: the point (12, 2) is the far corner of the tile whose origin is (8, 0).
        #expect(abs(m[0] * 12 + m[3] * 2 + m[6] - 1) < 1e-12)
        #expect(abs(m[1] * 12 + m[4] * 2 + m[7] - 1) < 1e-12)
    }

    @Test func `shader and backdrop have no built in program`() {
        let red = Color.red.resolve(in: EnvironmentValues())

        #expect(throws: RenderingError.unsupported("backdrop shading")) {
            try Self.make(.backdrop(red))
        }
        let shader = Shader.Resolved(function: ShaderFunction(library: .init(data: Data()), name: "x"), arguments: [])
        #expect(throws: RenderingError.self) {
            try Self.make(.shader(shader, Self.bounds))
        }
    }

    @Test func `every program uniform is reserved`() throws {
        let geometries: [GraphicsContext.GradientGeometry] = [
            .axial(.zero, Point3D(x: 1, y: 0)), .radial(.zero, 0, 1), .radial2(.zero, 0, Point3D(x: 1, y: 0), 1),
            .conic(.zero, 0), .angular(.zero, .radians(0), .radians(1)), .elliptical(Self.bounds, 0, 1),
        ]
        for geometry in geometries {
            let (descriptor, uniforms) = try Self.make(.gradient(Self.twoStops(), geometry, []))
            let reserved = Set(descriptor.reservedUniforms)
            #expect(reserved.isSuperset(of: uniforms.names), "\(descriptor.path) sets an unreserved uniform")
            // Everything except the projection, which the renderer sets.
            #expect(Set(uniforms.names) == reserved.subtracting(["uProjection"]), "\(descriptor.path) leaves a uniform unset")
        }
    }

    // MARK: - Driver

    @Test func `apply uploads only uniforms the program uses`() throws {
        let driver = FakeGLProgramDriver()
        let program = try ShaderCache(driver: driver).program(for: .color)
        var uniforms = ShaderUniforms()
        uniforms.set("uColor", .vec4(1, 0, 0, 1))
        uniforms.set("missingUniform", .float(3))

        program.apply(uniforms)

        #expect(driver.usedPrograms == [program.identifier])
        #expect(driver.uploaded.count == 1)
        #expect(driver.uploaded.first?.value == .vec4(1, 0, 0, 1))
    }

    @Test func `setting A name twice replaces it`() {
        var uniforms = ShaderUniforms()
        uniforms.set("a", .float(1))
        uniforms.set("b", .int(2))
        uniforms.set("a", .float(3))

        #expect(uniforms.names == ["a", "b"])
        #expect(uniforms["a"] == .float(3))
    }
}
