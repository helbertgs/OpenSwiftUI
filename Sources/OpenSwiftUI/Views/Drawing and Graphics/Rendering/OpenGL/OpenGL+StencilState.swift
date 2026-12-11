//
// OpenGL+StencilState.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL {
  /// The complete stencil state of a draw. Front and back faces differ only for the non-zero winding count.
  struct StencilState: Equatable, Sendable {
    var isEnabled = false
    var compare: Rendering.OpenGL.StencilCompare = .always
    var reference = 0
    var compareMask = 0xFF
    var writeMask = 0xFF
    var front = Rendering.OpenGL.StencilOperations()
    var back = Rendering.OpenGL.StencilOperations()

    static let disabled = Rendering.OpenGL.StencilState()
  }
}
