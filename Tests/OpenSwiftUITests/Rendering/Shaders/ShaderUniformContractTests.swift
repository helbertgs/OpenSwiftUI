//
// ShaderUniformContractTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
@testable import OpenSwiftUI
import Testing

@Suite("ShaderUniformContract")
struct ShaderUniformContractTests {
    /// The `(type, name)` pairs of every `uniform` declaration in a GLSL source. Comments are ignored.
    static func declaredUniforms(in source: String) -> [(type: String, name: String)] {
        let code = source.split(separator: "\n", omittingEmptySubsequences: false)
            .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? String(line) }
            .joined(separator: "\n")
        let pattern = /uniform\s+(\w+)\s+(\w+)\s*(?:\[[^\]]*\])?\s*;/
        return code.matches(of: pattern).map { (String($0.output.1), String($0.output.2)) }
    }

    @Test(arguments: ShaderProgramDescriptor.all)
    func `declared names equal the reserved uniforms`(descriptor: ShaderProgramDescriptor) throws {
        let sources = try ShaderSource.load(descriptor)
        let all = [sources.vertex, sources.fragment, sources.geometry].compactMap(\.self)
        let declared = Set(all.flatMap { Self.declaredUniforms(in: $0).map(\.name) })

        #expect(declared == Set(descriptor.reservedUniforms), "\(descriptor.path): declared \(declared.sorted()) reserved \(descriptor.reservedUniforms.sorted())")
        #expect(Set(descriptor.reservedUniforms).count == descriptor.reservedUniforms.count, "\(descriptor.path) lists a uniform twice")
    }

    @Test(arguments: ShaderProgramDescriptor.all)
    func `every vertex shader declares the projection`(descriptor: ShaderProgramDescriptor) throws {
        let vertex = try ShaderSource.load(descriptor).vertex
        let projection = Self.declaredUniforms(in: vertex).first { $0.name == "uProjection" }

        #expect(projection?.type == "mat4")
    }

    @Test func `parser reads arrays and ignores comments`() {
        let source = """
        uniform vec4 uColors[MAX_COLOR_STOPS]; // uniform float uHidden;
        // uniform int uCommented;
        uniform   sampler2D   uImage;
        """

        let declared = Self.declaredUniforms(in: source)

        #expect(declared.map(\.name) == ["uColors", "uImage"])
        #expect(declared.map(\.type) == ["vec4", "sampler2D"])
    }

    // MARK: - Gradients

    private static func stopsBlock(_ descriptor: ShaderProgramDescriptor) throws -> String {
        let fragment = try ShaderSource.load(descriptor).fragment
        let begin = try #require(fragment.range(of: "// BEGIN stops"), "\(descriptor.path) has no BEGIN marker")
        let end = try #require(fragment.range(of: "// END stops"), "\(descriptor.path) has no END marker")
        return String(fragment[begin.lowerBound ..< end.upperBound])
    }

    @Test func `stop evaluation is byte identical across gradients`() throws {
        let canonical = try Self.stopsBlock(.linearGradient)

        for descriptor in ShaderProgramDescriptor.gradients {
            #expect(try Self.stopsBlock(descriptor) == canonical, "\(descriptor.path) drifted from LinearGradient/fragment.glsl")
        }
    }

    @Test func `stop evaluation names the canonical copy`() throws {
        for descriptor in ShaderProgramDescriptor.gradients {
            #expect(try Self.stopsBlock(descriptor).contains("ShapeStyle/LinearGradient/fragment.glsl"))
        }
    }

    @Test func `stop evaluation matches the spread modes of the software backend`() throws {
        let block = try Self.stopsBlock(.linearGradient)

        #expect(block.contains("// 0 = pad, 1 = repeat, 2 = mirror."))
        #expect(block.contains("uSpread == 1"))
        #expect(block.contains("uSpread == 2"))
    }

    @Test func `gradient folders hold the expected uniforms`() {
        #expect(Set(ShaderProgramDescriptor.angularGradient.reservedUniforms).isSuperset(of: ["uCenter", "uStartAngle", "uEndAngle", "uIsConic"]))
        #expect(ShaderProgramDescriptor.ellipticalGradient.reservedUniforms.contains("uGradientTransform"))
        #expect(Set(ShaderProgramDescriptor.imagePaint.reservedUniforms).isSuperset(of: ["uProjection", "uImage", "uTextureTransform", "uOpacity"]))
    }
}
