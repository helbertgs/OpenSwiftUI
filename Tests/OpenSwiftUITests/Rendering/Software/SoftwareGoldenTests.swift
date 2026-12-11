//
// SoftwareGoldenTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Renders representative scenes at 128×128 and compares them with stored images.
///
/// The scenes live in `GoldenScenes`, which the GL backend renders too. Goldens live in `Tests/OpenSwiftUITests/Rendering/Golden/<platform>/`.
/// Create them with `OPENSWIFTUI_UPDATE_GOLDEN=1 swift test`. A missing golden cancels the test instead of failing it.
@MainActor
@Suite("SoftwareGolden")
struct SoftwareGoldenTests {
    static let size = GoldenScenes.size

    static func check(_ name: String) throws {
        let surface = try Software.Renderer.render(GoldenScenes.scene(name).list, size: size)
        try GoldenImages.assertMatchesGolden(name, pixels: surface.bytes, width: surface.width, height: surface.height, tolerance: 1)
    }

    @Test func shapes() throws { try Self.check("shapes") }
    @Test func gradients() throws { try Self.check("gradients") }
    @Test func clips() throws { try Self.check("clips") }

    @Test func groups() throws {
        try Self.check("groups-opacity")
        try Self.check("groups-mask")
    }

    @Test func blend() throws { try Self.check("blend") }
    @Test func effects() throws { try Self.check("effects") }

    /// Wrapped, centered and truncated paragraphs in `tiny-test.ttf` (the glyphs are plain boxes, so only layout shows).
    @Test func text() throws { try Self.check("text") }

    @Test func `every golden scene is listed`() {
        #expect(GoldenScenes.all.map(\.name) == ["shapes", "gradients", "clips", "groups-opacity", "groups-mask", "blend", "effects", "text"])
    }
}
