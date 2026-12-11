//
// OpenGLSoftwareComparisonTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

/// Renders every scene of `SoftwareGoldenTests`, and the extra scenes of the GL stories, in both backends.
///
/// Run it with `OPENSWIFTUI_RUN_GL_TESTS=1`. It records the GPU and driver in the output (`GL_COMPARISON GPU: ...`), and a scene that
/// is off prints its `PixelComparisonReport`.
///
/// The measure is the mean channel difference of the whole scene, in 1/255 steps: at most 1, or at most 2 for scenes tagged `curvedEdges`.
/// A single anti-aliased pixel can differ by more, because the GPU resolves 4 samples where software computes exact coverage.
@MainActor
@Suite("GLSoftwareComparison")
struct OpenGLSoftwareComparisonTests {
    @Test func `the comparison covers every golden scene`() {
        let compared = Set((GoldenScenes.all + GoldenScenes.extras).map(\.name))
        for scene in GoldenScenes.all { #expect(compared.contains(scene.name), "\(scene.name)") }
        #expect(GoldenScenes.all.filter(\.isGolden).count == GoldenScenes.all.count)
        #expect(GoldenScenes.extras.allSatisfy { !$0.isGolden })
    }

    @Test func `curved scene tolerances are two and the rest are one`() {
        #expect(GoldenScenes.scene("shapes").curvedEdges)
        #expect(GoldenScenes.scene("clips").curvedEdges)
        #expect(!GoldenScenes.scene("gradients").curvedEdges)
        #expect(!GoldenScenes.scene("groups-opacity").curvedEdges)
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `every scene matches software`() throws {
        let problems = try OpenGLChecks.everyScene()
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }
}
