//
// VectorArithmetic+OpenSpatial.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

// The OpenSpatial types animate as vectors of `Double` (AGENTS.md: no `Float`, no CoreGraphics).

extension Point3D: VectorArithmetic {
    public mutating func scale(by rhs: Double) { self = Point3D(x: x * rhs, y: y * rhs, z: z * rhs) }
}

extension Size3D: VectorArithmetic {
    public var magnitudeSquared: Double { width * width + height * height + depth * depth }
    public mutating func scale(by rhs: Double) {
        self = Size3D(width: width * rhs, height: height * rhs, depth: depth * rhs)
    }
}

extension Vector3D: VectorArithmetic {
    public var magnitudeSquared: Double { x * x + y * y + z * z }
    public mutating func scale(by rhs: Double) { self = Vector3D(x: x * rhs, y: y * rhs, z: z * rhs) }
    public func scaled(by rhs: Double) -> Vector3D { Vector3D(x: x * rhs, y: y * rhs, z: z * rhs) }
}

extension Rect3D: @retroactive AdditiveArithmetic {
    public static func + (lhs: Rect3D, rhs: Rect3D) -> Rect3D {
        Rect3D(origin: lhs.origin + rhs.origin, size: lhs.size + rhs.size)
    }

    public static func - (lhs: Rect3D, rhs: Rect3D) -> Rect3D {
        Rect3D(origin: lhs.origin - rhs.origin, size: lhs.size - rhs.size)
    }
}

extension Rect3D: VectorArithmetic {
    public var magnitudeSquared: Double { origin.magnitudeSquared + size.magnitudeSquared }
    public mutating func scale(by rhs: Double) { self = scaled(by: rhs) }
    public func scaled(by rhs: Double) -> Rect3D {
        Rect3D(origin: origin.scaled(by: rhs), size: size.scaled(by: rhs))
    }
}
