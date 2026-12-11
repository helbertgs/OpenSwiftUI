//
// OpenGL+ColorAttachment.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL {
  /// What a framebuffer's color attachment points at.
  enum ColorAttachment: Equatable, Sendable {
    case renderbuffer(Int)
    case texture(Int)
  }
}
