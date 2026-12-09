//
// ShaderUniforms.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// The uniform values for one draw, by name.
///
/// Every value is a `Double` or an `Int`, so the mapping from a ``GraphicsContext/ResolvedShading`` to uniforms is a pure
/// function that tests can check without a GPU. Narrowing to `GLfloat` and `GLint` happens only in the driver (`GLProgramDriver.setUniform`).
struct ShaderUniforms : Equatable, Sendable {

    /// One uniform value.
    enum Value : Equatable, Sendable {
        case float(Double)
        case vec2(Double, Double)
        case vec3(Double, Double, Double)
        case vec4(Double, Double, Double, Double)
        /// Nine values, column-major, as GLSL reads a `mat3`.
        case mat3([Double])
        /// Sixteen values, column-major, as GLSL reads a `mat4`.
        case mat4([Double])
        case int(Int)
        case ivec2(Int, Int)
        case floatArray([Double])
        /// Four values per element.
        case vec4Array([Double])
        /// A texture unit.
        case sampler(Int)
    }

    /// A named value.
    struct Entry : Equatable, Sendable {
        let name: String
        let value: Value
    }

    /// The entries in the order they were set. A name appears once.
    private(set) var entries: [Entry] = []

    init() {}

    /// The value set for `name`, if any.
    subscript(name: String) -> Value? {
        entries.first { $0.name == name }?.value
    }

    /// Sets `name`, replacing an earlier value of the same name.
    mutating func set(_ name: String, _ value: Value) {
        if let index = entries.firstIndex(where: { $0.name == name }) {
            entries[index] = Entry(name: name, value: value)
        } else {
            entries.append(Entry(name: name, value: value))
        }
    }

    /// The names that are set.
    var names: [String] {
        entries.map(\.name)
    }
}

// MARK: - From a resolved shading

extension ShaderUniforms {

    /// Chooses the built-in program for `shading` and fills its uniforms. `uProjection` is left to the renderer.
    ///
    /// - Parameters:
    ///   - shading: What fills the pixels.
    ///   - bounds: The bounds of the filled content, in the space `transform` starts from.
    ///   - transform: Maps the space of `shading` to device pixels. Geometry in the uniforms is already in device space.
    ///     Radii scale by the square root of its determinant. Angles turn by its rotation. A transform that cannot be
    ///     inverted leaves the tile and ellipse maps as identity, and the renderer should skip the draw.
    /// - Throws: `unsupported` for shaders and backdrops, which have no built-in program.
    static func make(
        for shading: GraphicsContext.ResolvedShading,
        bounds: Rect3D,
        transform: AffineTransform3D
    ) throws(RenderingError) -> (ShaderProgramDescriptor, ShaderUniforms) {
        var uniforms = ShaderUniforms()
        switch shading {
        case .color(let color):
            uniforms.set("uColor", .premultiplied(color))
            return (.color, uniforms)

        case .levels(let levels):
            guard let first = levels.first else {
                uniforms.set("uColor", .vec4(0, 0, 0, 0))
                return (.color, uniforms)
            }
            return try make(for: first, bounds: bounds, transform: transform)

        case .gradient(let gradient, let geometry, let options):
            let descriptor = uniforms.setGradient(gradient, geometry: geometry, spread: ResolvedGradient.Spread(options: options), transform: transform)
            return (descriptor, uniforms)

        case .tiledImage(let image, let origin, let sourceRect, let scale):
            uniforms.setTiledImage(image, origin: origin, sourceRect: sourceRect, scale: scale, transform: transform)
            return (.imagePaint, uniforms)

        case .shader:
            throw .unsupported("a user shader has no built-in program")
        case .backdrop:
            throw .unsupported("backdrop shading")
        }
    }

    // MARK: Gradients

    private mutating func setGradient(
        _ gradient: ResolvedGradient,
        geometry: GraphicsContext.GradientGeometry,
        spread: ResolvedGradient.Spread,
        transform: AffineTransform3D
    ) -> ShaderProgramDescriptor {
        let t = transform.components2D
        let determinant = t.a * t.d - t.b * t.c
        let scale = abs(determinant).squareRoot()
        let rotation = atan2(t.b, t.a)

        func device(_ point: Point3D) -> Value {
            let p = transform.apply(to: point)
            return .vec2(p.x, p.y)
        }

        let descriptor: ShaderProgramDescriptor
        switch geometry {
        case .axial(let start, let end):
            set("uStart", device(start))
            set("uEnd", device(end))
            descriptor = .linearGradient

        case .radial(let center, let startRadius, let endRadius):
            set("uStartCenter", device(center))
            set("uStartRadius", .float(startRadius * scale))
            set("uEndCenter", device(center))
            set("uEndRadius", .float(endRadius * scale))
            descriptor = .radialGradient

        case .radial2(let startCenter, let startRadius, let endCenter, let endRadius):
            set("uStartCenter", device(startCenter))
            set("uStartRadius", .float(startRadius * scale))
            set("uEndCenter", device(endCenter))
            set("uEndRadius", .float(endRadius * scale))
            descriptor = .radialGradient

        case .conic(let center, let angle):
            set("uCenter", device(center))
            set("uStartAngle", .float(angle + rotation))
            set("uEndAngle", .float(angle + rotation + 2 * .pi))
            set("uIsConic", .int(1))
            descriptor = .angularGradient

        case .angular(let center, let start, let end):
            set("uCenter", device(center))
            set("uStartAngle", .float(start.radians + rotation))
            set("uEndAngle", .float(end.radians + rotation))
            set("uIsConic", .int(0))
            descriptor = .angularGradient

        case .elliptical(let rect, let startRadius, let endRadius):
            let width = max(rect.size.width, 1e-12)
            let height = max(rect.size.height, 1e-12)
            let toUnitSpace = (transform.inverted() ?? .identity)
                .concatenating(.translation(x: -rect.midX, y: -rect.midY))
                .concatenating(.scale(x: 1 / width, y: 1 / height))
            set("uGradientTransform", .mat3(toUnitSpace.columnMajor3x3))
            set("uStartRadius", .float(startRadius))
            set("uEndRadius", .float(endRadius))
            descriptor = .ellipticalGradient
        }

        setStops(gradient, spread: spread)
        return descriptor
    }

    /// Stops are straight colors: sRGB-encoded, or linear with `.linearColor`. The shader interpolates, converts and premultiplies.
    private mutating func setStops(_ gradient: ResolvedGradient, spread: ResolvedGradient.Spread) {
        var colors: [Double] = []
        colors.reserveCapacity(gradient.stops.count * 4)
        for stop in gradient.stops {
            let color = stop.color
            if gradient.interpolatesInLinearLight {
                colors += [color.linearRed, color.linearGreen, color.linearBlue, color.opacity]
            } else {
                colors += [color.red, color.green, color.blue, color.opacity]
            }
        }
        set("uStopCount", .int(gradient.stops.count))
        set("uColors", .vec4Array(colors))
        set("uLocations", .floatArray(gradient.stops.map(\.location)))
        switch spread {
        case .pad: set("uSpread", .int(0))
        case .repeat: set("uSpread", .int(1))
        case .mirror: set("uSpread", .int(2))
        }
        set("uLinearColor", .int(gradient.interpolatesInLinearLight ? 1 : 0))
    }

    // MARK: Image paint

    private mutating func setTiledImage(
        _ image: GraphicsImage,
        origin: Point3D,
        sourceRect: Rect3D,
        scale: Double,
        transform: AffineTransform3D
    ) {
        let width = Double(image.width)
        let height = Double(image.height)
        let pointsPerPixel = scale / max(image.scale, 1e-9)
        let tileWidth = max(1, (sourceRect.size.width * width).rounded()) * pointsPerPixel
        let tileHeight = max(1, (sourceRect.size.height * height).rounded()) * pointsPerPixel
        let toTile = (transform.inverted() ?? .identity)
            .concatenating(.translation(x: -origin.x, y: -origin.y))
            .concatenating(.scale(x: 1 / tileWidth, y: 1 / tileHeight))
        set("uImage", .sampler(0))
        set("uTextureTransform", .mat3(toTile.columnMajor3x3))
        set("uSourceRect", .vec4(sourceRect.origin.x, sourceRect.origin.y, sourceRect.size.width, sourceRect.size.height))
        set("uOpacity", .float(1))
    }
}

// MARK: - From user shader arguments

extension ShaderUniforms {

    /// The uniforms of a user shader: `uBounds`, and argument `i` as `uArg<i>`.
    ///
    /// Images bind to texture units 0, 1, ... in argument order. Colors are linear and premultiplied. `uProjection` is left to
    /// the renderer, and `uTime` is not set.
    static func make(for shader: Shader.Resolved, bounds: Rect3D) -> ShaderUniforms {
        var uniforms = ShaderUniforms()
        uniforms.set("uBounds", .vec4(bounds.origin.x, bounds.origin.y, bounds.size.width, bounds.size.height))
        var unit = 0
        for (index, argument) in shader.arguments.enumerated() {
            let name = "uArg\(index)"
            switch argument.resolved(in: EnvironmentValues()).storage {
            case .float(let x): uniforms.set(name, .float(x))
            case .float2(let x, let y): uniforms.set(name, .vec2(x, y))
            case .float3(let x, let y, let z): uniforms.set(name, .vec3(x, y, z))
            case .float4(let x, let y, let z, let w): uniforms.set(name, .vec4(x, y, z, w))
            case .array(let values): uniforms.set(name, .floatArray(values))
            case .image:
                uniforms.set(name, .sampler(unit))
                unit += 1
            case .boundingRect:
                uniforms.set(name, .vec4(bounds.origin.x, bounds.origin.y, bounds.size.width, bounds.size.height))
            case .resolvedColor(let color):
                uniforms.set(name, .premultiplied(color))
            case .resolvedColorArray(let colors):
                uniforms.set(name, .vec4Array(colors.flatMap { color -> [Double] in
                    [color.linearRed * color.opacity, color.linearGreen * color.opacity, color.linearBlue * color.opacity, color.opacity]
                }))
            case .color, .colorArray:
                break // `resolved(in:)` replaced them.
            }
        }
        return uniforms
    }
}

extension ShaderUniforms.Value {

    /// A color as linear components premultiplied by its opacity.
    static func premultiplied(_ color: Color.Resolved) -> ShaderUniforms.Value {
        .vec4(color.linearRed * color.opacity, color.linearGreen * color.opacity, color.linearBlue * color.opacity, color.opacity)
    }
}

extension AffineTransform3D {

    /// The 2D part as a GLSL `mat3`, column-major, so that `M * vec3(x, y, 1)` gives the same point as ``apply(to:)``.
    var columnMajor3x3: [Double] {
        let t = components2D
        return [t.a, t.b, 0, t.c, t.d, 0, t.tx, t.ty, 1]
    }
}
