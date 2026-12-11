//
// OpenGL+StencilBits.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

extension Rendering.OpenGL {
  /// How the 8 stencil bits are shared.
  enum StencilBits {
    /// The first non-rectangular clip.
    static let firstClip = 0x80
    /// The second one.
    static let secondClip = 0x40
    /// The bits that count winding while a path is filled.
    static let winding = 0x3F
  }
}
