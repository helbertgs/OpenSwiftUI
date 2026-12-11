//
// LayeringTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import Testing

/// The window system and the graphics library are details behind ports: only their adapters may import them.
@Suite("Layering")
struct LayeringTests {
    private static let sources: URL = {
        var url = URL(fileURLWithPath: #filePath)
        while url.lastPathComponent != "Tests" { url.deleteLastPathComponent() }
        return url.deletingLastPathComponent().appendingPathComponent("Sources/OpenSwiftUI")
    }()

    /// The files under `Sources/OpenSwiftUI` that contain `import <module>`, relative to it.
    private static func files(importing module: String) -> [String] {
        guard let enumerator = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil) else { return [] }
        var result: [String] = []
        for case let url as URL in enumerator where url.pathExtension == "swift" {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            let imports = text.split(separator: "\n").contains { $0.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "@preconcurrency ", with: "") == "import \(module)" }
            if imports { result.append(String(url.path.dropFirst(sources.path.count + 1))) }
        }
        return result
    }

    @Test func `open GLFW is imported only by the GLFW adapter`() {
        let files = Self.files(importing: "OpenGLFW")

        #expect(!files.isEmpty)
        #expect(files.allSatisfy { $0.contains("/Windowing/GLFW/") }, "\(files)")
    }

    @Test func `open GLAD is imported only by the open GL renderer`() {
        let files = Self.files(importing: "OpenGLAD")

        #expect(!files.isEmpty)
        #expect(files.allSatisfy { $0.contains("/Rendering/OpenGL/") }, "\(files)")
    }
}
