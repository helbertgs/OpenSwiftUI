//
// OpenGL+Clip.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

extension Rendering.OpenGL {
  /// The area that later drawing may touch on the GPU.
  ///
  /// `region` is a pixel rectangle, applied with `glScissor`. `stencilClips` are the clips that are not pixel-aligned rectangles:
  /// they live in the stencil buffer, the first in bit `0x80` and the second in bit `0x40`. When more are nested, bit `0x40` keeps
  /// the intersection of every clip from the second on, and is rebuilt by replaying the stack when one of them ends.
  struct Clip {

    /// A clip that is written into the stencil buffer.
    struct Stencil {
      var polylines: [PathFlattener.Polyline]
      var evenOdd: Bool
      var inverse: Bool
    }

    var region: Pixel.Region
    var stencilClips: [Stencil] = []

    /// The stencil bits that must be set for a pixel to be drawn.
    var mask: Int {
      switch stencilClips.count {
      case 0: 0
      case 1: Rendering.OpenGL.StencilBits.firstClip
      default: Rendering.OpenGL.StencilBits.firstClip | Rendering.OpenGL.StencilBits.secondClip
      }
    }
  }
}
