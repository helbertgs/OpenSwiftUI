//
// OpenGL+TextureFilter.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL {
  enum TextureFilter: Equatable, Hashable, Sendable {
    case nearest
    case linear
  }
}
