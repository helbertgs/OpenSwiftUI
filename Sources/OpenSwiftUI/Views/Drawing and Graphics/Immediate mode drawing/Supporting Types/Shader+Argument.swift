//
// Shader+Argument.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 22, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

extension Shader {
    
    /// A single uniform argument value to a shader function.
    public struct Argument : Equatable, Hashable, Sendable, SendableMetatype {
        
        let storage: Storage
        
        init(storage: Storage) {
            self.storage = storage
        }
        
        /// Returns an argument value representing the GLSL value
        /// `float(x)`.
        public static func float<T>(_ x: T) -> Shader.Argument where T : BinaryFloatingPoint {
            .init(
                storage: .float(Double(x))
            )
        }
        
        /// Returns an argument value representing the GLSL value
        /// `float2(x, y)`.
        public static func float2<T>(_ x: T, _ y: T) -> Shader.Argument where T : BinaryFloatingPoint {
            .init(
                storage: .float2(
                    Double(x),
                    Double(y)
                )
            )
        }
        
        /// Returns an argument value representing the GLSL value
        /// `float3(x, y, z)`.
        public static func float3<T>(_ x: T, _ y: T, _ z: T) -> Shader.Argument where T : BinaryFloatingPoint {
            .init(
                storage: .float3(
                    Double(x),
                    Double(y),
                    Double(z)
                )
            )
        }
        
        /// Returns an argument value representing the GLSL value
        /// `float4(x, y, z, w)`.
        public static func float4<T>(_ x: T, _ y: T, _ z: T, _ w: T) -> Shader.Argument where T : BinaryFloatingPoint {
            .init(
                storage: .float4(
                    Double(x),
                    Double(y),
                    Double(z),
                    Double(w)
                )
            )
        }
        
        /// Returns an argument value representing the GLSL value
        /// `float2(point.x, point.y)`.
        public static func float2(_ point: Point3D) -> Shader.Argument {
            .init(
                storage: .float2(
                    point.x,
                    point.y
                )
            )
        }
        
        /// Returns an argument value representing the GLSL value
        /// `float2(size.width, size.height)`.
        public static func float2(_ size: Size3D) -> Shader.Argument {
            .init(
                storage: .float2(
                    size.width,
                    size.height
                )
            )
        }
        
        /// Returns an argument value representing the GLSL value
        /// `float2(vector.dx, vector.dy)`.
        public static func float2(_ vector: Vector3D) -> Shader.Argument {
            .init(
                storage: .float2(vector.x, vector.y)
            )
        }
        
        /// Returns an argument value defined by the provided array of floating point numbers.
        public static func floatArray(_ array: [Float]) -> Shader.Argument {
            .init(storage: .array(array.map { Double($0) }))
        }
        
        /// Returns an argument value representing the bounding rect of
        /// the shape or view that the shader is attached to, as
        /// `float4(x, y, width, height)`. This value is undefined for
        /// shaders that do not have a natural bounding rect (e.g.
        /// filter effects drawn into `GraphicsContext`).
        public static var boundingRect: Shader.Argument {
            .init(storage: .boundingRect)
        }
        
        /// Returns an argument value representing `color`. When passed
        /// to a MSL function it will convert to a `flaot4` value, as a
        /// premultiplied color in the target color space.
        public static func color(_ color: Color) -> Shader.Argument {
            .init(storage: .color(color))
        }
        
        /// Returns an argument value defined by the provided array of color values.
        public static func colorArray(_ array: [Color]) -> Shader.Argument {
            .init(storage: .colorArray(array))
        }
        
        /// Returns an argument value defined by the provided image.
        public static func image(_ image: Image) -> Shader.Argument {
            .init(storage: .image(image))
        }
    }
}

extension Shader.Argument {
    enum Storage : Equatable, Hashable, Sendable {
        case float(Double)
        case float2(Double, Double)
        case float3(Double, Double, Double)
        case float4(Double, Double, Double, Double)
        case array([Double])
        case image(Image)
        /// The bounds of the shape or view, bound as `vec4(x, y, width, height)`.
        case boundingRect
        /// A color that is not resolved yet.
        case color(Color)
        case colorArray([Color])
        /// A color resolved in an environment.
        case resolvedColor(Color.Resolved)
        case resolvedColorArray([Color.Resolved])
    }

    /// The argument with its colors resolved in `environment`.
    func resolved(in environment: EnvironmentValues) -> Shader.Argument {
        switch storage {
        case .color(let color):
            return .init(storage: .resolvedColor(color.resolve(in: environment)))
        case .colorArray(let colors):
            return .init(storage: .resolvedColorArray(colors.map { $0.resolve(in: environment) }))
        default:
            return self
        }
    }
}
