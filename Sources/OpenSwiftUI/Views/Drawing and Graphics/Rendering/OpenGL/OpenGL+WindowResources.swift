//
// OpenGL+WindowResources.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// The GL objects a window owns, deleted in a fixed order while its context is current.
  @MainActor
  protocol WindowResources: AnyObject {
      /// Deletes every shader program.
      func invalidateShaders()

      /// Deletes every texture.
      func deleteTextures()

      /// Deletes every framebuffer and renderbuffer.
      func deleteFramebuffers()

      /// Deletes the vertex arrays and buffers.
      func deleteBatches()
  }
}
