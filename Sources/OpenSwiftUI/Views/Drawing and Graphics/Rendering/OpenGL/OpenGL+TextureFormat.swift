//
// OpenGL+TextureFormat.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL {
  /// How a texture's bytes are laid out on the GPU.
  enum TextureFormat: Equatable, Hashable, Sendable {
    /// `GL_SRGB8_ALPHA8`: four bytes, with the color channels sRGB-encoded.
    case srgba8
    /// `GL_R8`: one byte.
    case r8
  }
}
