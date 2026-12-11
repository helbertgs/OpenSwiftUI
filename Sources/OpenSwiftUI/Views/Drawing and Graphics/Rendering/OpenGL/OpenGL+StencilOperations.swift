//
// OpenGL+StencilOperations.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL {
  /// The stencil operations of one face.
  struct StencilOperations: Equatable, Sendable {
    var stencilFail: Rendering.OpenGL.StencilOperation = .keep
    var depthFail: Rendering.OpenGL.StencilOperation = .keep
    var pass: Rendering.OpenGL.StencilOperation = .keep

    /// Only `pass` does something.
    init(pass: Rendering.OpenGL.StencilOperation) { self.pass = pass }
    init() {}
  }
}
