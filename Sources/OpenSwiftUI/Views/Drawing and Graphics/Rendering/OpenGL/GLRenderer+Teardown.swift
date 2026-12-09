//
// GLRenderer+Teardown.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension GLRenderer : GLWindowResources {

    func invalidateShaders() {
        shaders.invalidate()
    }

    func deleteTextures() {
        textures.removeAll()
        atlases.removeAll()
    }

    func deleteFramebuffers() {
        targets.removeAll()
        root?.release()
        root = nil
        currentFrame = nil
    }

    /// Deletes the vertex array and buffer. The renderer cannot draw afterwards.
    func deleteBatches() {
        batch.release()
    }
}
