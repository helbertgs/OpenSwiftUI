//
// ShaderSourceTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import Testing
@testable import OpenSwiftUI

@Suite("ShaderSource")
struct ShaderSourceTests {

    @Test(arguments: ShaderProgramDescriptor.all)
    func everyDescriptorLoads(descriptor: ShaderProgramDescriptor) throws {
        let sources = try ShaderSource.load(descriptor)

        #expect(sources.vertex.hasPrefix("#version 330 core"), "\(descriptor.path) vertex")
        #expect(sources.fragment.hasPrefix("#version 330 core"), "\(descriptor.path) fragment")
        if let geometry = sources.geometry {
            #expect(geometry.hasPrefix("#version 330 core"), "\(descriptor.path) geometry")
        }
    }

    @Test func descriptorsAreUnique() {
        #expect(Set(ShaderProgramDescriptor.all).count == ShaderProgramDescriptor.all.count)
        #expect(Set(ShaderProgramDescriptor.all.map(\.path)).count == ShaderProgramDescriptor.all.count)
    }

    @Test func missingProgramThrowsWithThePathSearched() {
        let fake = ShaderProgramDescriptor(category: .shapeStyle, name: "DoesNotExist", reservedUniforms: [])

        do {
            _ = try ShaderSource.load(fake)
            Issue.record("Expected shaderSourceMissing")
        } catch {
            guard case .shaderSourceMissing(let path) = error else {
                Issue.record("Unexpected error \(error)")
                return
            }
            #expect(path.contains("ShapeStyle/DoesNotExist"))
        }
    }

    @Test func materialFolderOnlyHoldsAReadme() throws {
        let folder = ShaderSource.builtInRoot.appendingPathComponent("Material")
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)

        #expect(names == ["README.md"])
    }
}
