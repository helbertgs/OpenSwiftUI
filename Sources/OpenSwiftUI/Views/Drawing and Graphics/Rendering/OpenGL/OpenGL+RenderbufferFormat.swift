//
// OpenGL+RenderbufferFormat.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL {
  /// The formats of a renderbuffer.
  enum RenderbufferFormat: Equatable, Sendable {
    /// `GL_SRGB8_ALPHA8`
    case srgba8
    /// `GL_DEPTH24_STENCIL8`
    case depth24Stencil8
  }
}
