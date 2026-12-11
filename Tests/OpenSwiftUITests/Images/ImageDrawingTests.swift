//
// ImageDrawingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("ImageDrawing")
struct ImageDrawingTests {
    static let pixels = GraphicsImage(width: 2, height: 2, pixels: [UInt8](repeating: 255, count: 16))
    static let destination = Rect3D(x: 0, y: 0, width: 8, height: 8)
    static let env = EnvironmentValues()

    static func drawing(_ image: Image, environment: EnvironmentValues = env) throws -> ImageDrawing {
        try #require(image.resolve(in: environment)).drawing(in: destination, environment: environment)
    }

    static var plain: Image { Image(graphicsImage: pixels) }

    @Test func defaults() throws {
        let d = try Self.drawing(Self.plain)
        #expect(d.destination == Self.destination)
        #expect(d.interpolation == .medium && d.isAntialiased && d.resizingMode == .stretch)
        #expect(d.capInsets == EdgeInsets() && !d.isTemplate && d.tint == nil)
    }

    @Test func `resizable sets mode and insets`() throws {
        let insets = EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4)
        let d = try Self.drawing(Self.plain.resizable(capInsets: insets, resizingMode: .tile))
        #expect(d.resizingMode == .tile && d.capInsets == insets)
    }

    @Test(arguments: [Image.Interpolation.none, .low, .medium, .high])
    func `interpolation is mapped`(_ value: Image.Interpolation) throws {
        #expect(try Self.drawing(Self.plain.interpolation(value)).interpolation == value)
    }

    @Test func `antialiased is mapped`() throws {
        #expect(try Self.drawing(Self.plain.antialiased(false)).isAntialiased == false)
        #expect(try Self.drawing(Self.plain.antialiased(false).antialiased(true)).isAntialiased) // outermost wins
    }

    @Test func `modifiers combine and outer ones win`() throws {
        let d = try Self.drawing(Self.plain.interpolation(.none).resizable().interpolation(.high))
        #expect(d.interpolation == .high)
        #expect(d.resizingMode == .stretch)
    }

    // MARK: US-076

    @Test func `template tints with the default foreground black`() throws {
        let d = try Self.drawing(Self.plain.renderingMode(.template))
        #expect(d.isTemplate)
        #expect(d.tint == .color(Color.black.resolve(in: Self.env)))
    }

    @Test func `template tint follows the environment foreground`() throws {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(Color.red)
        let d = try Self.drawing(Self.plain.renderingMode(.template), environment: env)
        #expect(d.tint == .color(Color.red.resolve(in: env)))
    }

    @Test func `original mode has no tint`() throws {
        let d = try Self.drawing(Self.plain.renderingMode(.original))
        #expect(!d.isTemplate && d.tint == nil)
        #expect(try Self.drawing(Self.plain.renderingMode(.template).renderingMode(nil)).isTemplate == false)
    }
}
