//
// OpenGL+TextureSwizzle.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL {
  /// How a texture's channels are read in a shader.
  enum TextureSwizzle: Equatable, Hashable, Sendable {
    case identity
    /// `(r, r, r, 1)`
    case gray
    /// `(0, 0, 0, r)`
    case alpha
  }
}
