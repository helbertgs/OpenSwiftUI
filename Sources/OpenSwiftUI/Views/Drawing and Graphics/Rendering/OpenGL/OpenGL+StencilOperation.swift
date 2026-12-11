//
// OpenGL+StencilOperation.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL {
  enum StencilOperation: Equatable, Sendable {
    case keep, zero, replace, invert
    case incrementWrap, decrementWrap
  }
}
