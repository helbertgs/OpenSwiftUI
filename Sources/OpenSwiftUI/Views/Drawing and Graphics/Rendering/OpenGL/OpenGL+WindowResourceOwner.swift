//
// OpenGL+WindowResourceOwner.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

extension Rendering.OpenGL {
  /// A view that owns GL objects, which the window deletes before it is destroyed.
  @MainActor
  protocol WindowResourceOwner: AnyObject {
      var windowResources: [any Rendering.OpenGL.WindowResources] { get }
  }
}
