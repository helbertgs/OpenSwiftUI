//
// ShaderUniformBindingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
import Testing
@testable import OpenSwiftUI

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

    @Test func redAtHalfOpacityIsPremultipliedLinear() throws {
        let pureRed = Color(.sRGB, red: 1, green: 0, blue: 0)
        let red = pureRed.opacity(0.5).resolve(in: EnvironmentValues())

        let (descriptor, uniforms) = try Self.make(.color(red))

        #expect(descriptor == .color)
        let linearRed = pureRed.resolve(in: EnvironmentValues()).linearRed
        #expect(uniforms["uColor"] == .vec4(linearRed * 0.5, 0, 0, 0.5))
    }

    @Test func levelsUseTheFirstLevel() throws {
        let red = Color.red.resolve(in: EnvironmentValues())
        let blue = Color.blue.resolve(in: EnvironmentValues())

        let (descriptor, uniforms) = try Self.make(.levels([.color(red), .color(blue)]))

        #expect(descriptor == .color)
        #expect(uniforms["uColor"] == .premultiplied(red))
    }

    @Test func axialGradientGivesStopsSpreadAndDevicePoints() throws {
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

    @Test func spreadModes() throws {
        let geometry = GraphicsContext.GradientGeometry.axial(.zero, Point3D(x: 1, y: 0))
        for (options, expected) in [(GraphicsContext.GradientOptions([]), 0), ([.repeat], 1), ([.mirror], 2), ([.repeat, .mirror], 1)] {
            let (_, uniforms) = try Self.make(.gradient(Self.twoStops(), geometry, options))
            #expect(uniforms["uSpread"] == .int(expected))
        }
    }

    @Test func stopColorsAreEncodedUnlessInterpolatingInLinearLight() throws {
        let geometry = GraphicsContext.GradientGeometry.axial(.zero, Point3D(x: 1, y: 0))
        let red = Color.red.resolve(in: EnvironmentValues())

        let (_, encoded) = try Self.make(.gradient(Self.twoStops(), geometry, []))
        let (_, linear) = try Self.make(.gradient(Self.twoStops(linear: true), geometry, [.linearColor]))

        guard case .vec4Array(let encodedColors)? = encoded["uColors"], case .vec4Array(let linearColors)? = linear["uColors"] else {
            Issue.record("uColors missing")
            return
        }
        #expect(Array(encodedColors.prefix(4)) == [red.red, red.green, red.blue, red.opacity])
        #expect(Array(linearColors.prefix(4)) == [red.linearRed, red.linearGreen, red.linearBlue, red.opacity])
        #expect(linear["uLinearColor"] == .int(1))
    }

    @Test func radialRadiiScaleWithTheTransform() throws {
        let geometry = GraphicsContext.GradientGeometry.radial(Point3D(x: 5, y: 5), 1, 10)

        let (descriptor, uniforms) = try Self.make(.gradient(Self.twoStops(), geometry, []), transform: .scale(x: 3, y: 3))

        #expect(descriptor == .radialGradient)
        #expect(uniforms["uStartCenter"] == .vec2(15, 15))
        #expect(uniforms["uEndCenter"] == .vec2(15, 15))
        guard case .float(let start)? = uniforms["uStartRadius"], case .float(let end)? = uniforms["uEndRadius"] else {
            Issue.record("radii missing")
            return
        }
        #expect(abs(start - 3) < 1e-12)
        #expect(abs(end - 30) < 1e-12)
    }

    @Test func twoPointRadialKeepsBothCenters() throws {
        let geometry = GraphicsContext.GradientGeometry.radial2(Point3D(x: 0, y: 0), 2, Point3D(x: 10, y: 0), 4)

        let (descriptor, uniforms) = try Self.make(.gradient(Self.twoStops(), geometry, []))

        #expect(descriptor == .radialGradient)
        #expect(uniforms["uStartCenter"] == .vec2(0, 0))
        #expect(uniforms["uEndCenter"] == .vec2(10, 0))
    }

    @Test func conicAndAngularUseTheAngularProgram() throws {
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

    @Test func angularStartAngleFollowsTheTransformRotation() throws {
        let (_, uniforms) = try Self.make(.gradient(Self.twoStops(), .conic(.zero, 0), []), transform: .rotation(.radians(0.5)))

        guard case .float(let angle)? = uniforms["uStartAngle"] else {
            Issue.record("uStartAngle missing")
            return
        }
        #expect(abs(angle - 0.5) < 1e-12)
    }

    @Test func ellipticalMapsDeviceSpaceToTheUnitEllipse() throws {
        let rect = Rect3D(x: 10, y: 20, width: 100, height: 50)

        let (descriptor, uniforms) = try Self.make(.gradient(Self.twoStops(), .elliptical(rect, 0, 0.5), []))

        #expect(descriptor == .ellipticalGradient)
        guard case .mat3(let m)? = uniforms["uGradientTransform"] else {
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

    @Test func tiledImageUsesTheImagePaintProgram() throws {
        let image = GraphicsImage(width: 4, height: 2, pixels: [UInt8](repeating: 255, count: 4 * 2 * 4))
        let source = Rect3D(x: 0, y: 0, width: 1, height: 1)

        let (descriptor, uniforms) = try Self.make(.tiledImage(image, origin: Point3D(x: 8, y: 0), sourceRect: source, scale: 1))

        #expect(descriptor == .imagePaint)
        #expect(uniforms["uImage"] == .sampler(0))
        #expect(uniforms["uOpacity"] == .float(1))
        #expect(uniforms["uSourceRect"] == .vec4(0, 0, 1, 1))
        guard case .mat3(let m)? = uniforms["uTextureTransform"] else {
            Issue.record("uTextureTransform missing")
            return
        }
        // One tile is 4 x 2 points: the point (12, 2) is the far corner of the tile whose origin is (8, 0).
        #expect(abs(m[0] * 12 + m[3] * 2 + m[6] - 1) < 1e-12)
        #expect(abs(m[1] * 12 + m[4] * 2 + m[7] - 1) < 1e-12)
    }

    @Test func shaderAndBackdropHaveNoBuiltInProgram() {
        let red = Color.red.resolve(in: EnvironmentValues())

        #expect(throws: RenderingError.unsupported("backdrop shading")) {
            try Self.make(.backdrop(red))
        }
        let shader = Shader.Resolved(function: ShaderFunction(library: .init(data: Data()), name: "x"), arguments: [])
        #expect(throws: RenderingError.self) {
            try Self.make(.shader(shader, Self.bounds))
        }
    }

    @Test func everyProgramUniformIsReserved() throws {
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

    @Test func applyUploadsOnlyUniformsTheProgramUses() throws {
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

    @Test func settingANameTwiceReplacesIt() {
        var uniforms = ShaderUniforms()
        uniforms.set("a", .float(1))
        uniforms.set("b", .int(2))
        uniforms.set("a", .float(3))

        #expect(uniforms.names == ["a", "b"])
        #expect(uniforms["a"] == .float(3))
    }
}
