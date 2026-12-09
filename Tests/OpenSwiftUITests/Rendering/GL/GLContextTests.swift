//
// GLContextTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency
import OpenGLAD
import Testing
@testable import OpenSwiftUI

/// Needs a display and a GPU driver. Set `OPENSWIFTUI_RUN_GL_TESTS=1` to run it.
@MainActor
@Suite("GLContext", .enabled(if: GLTestContext.isEnabled, "Set OPENSWIFTUI_RUN_GL_TESTS=1 to run the GL tests."))
struct GLContextTests {

    @Test func contextIsThreeThreeOrHigher() throws {
        let context = try GLTestContext.make(width: 16, height: 16)
        _ = context

        let pointer = try #require(glad_glGetString(GLenum(GL_VERSION)))
        let version = String(cString: pointer)
        let numbers = version.split(whereSeparator: { !$0.isNumber && $0 != "." }).first?.split(separator: ".").compactMap { Int($0) } ?? []
        let major = numbers.first ?? 0
        let minor = numbers.count > 1 ? numbers[1] : 0
        #expect(major > 3 || (major == 3 && minor >= 3), "GL_VERSION is \(version)")
    }

    @Test func defaultFramebufferHasEightStencilBits() throws {
        let context = try GLTestContext.make(width: 16, height: 16)
        _ = context

        var bits: GLint = 0
        glad_glGetFramebufferAttachmentParameteriv(
            GLenum(GL_FRAMEBUFFER), GLenum(GL_STENCIL), GLenum(GL_FRAMEBUFFER_ATTACHMENT_STENCIL_SIZE), &bits
        )
        #expect(bits == 8)
    }
}
