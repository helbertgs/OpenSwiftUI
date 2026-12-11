//
// OpenGL+ShadowRenderer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension Rendering.OpenGL {
  /// The numbers the GL blur and shadow share with the software backend, and the blur itself.
  ///
  /// The blur is a two-pass separable Gaussian run by `Internal/Blur`. σ follows the same rule as software
  /// (`Software.Filters.sigma`: half the radius, times the transform's scale), and the kernel reaches `ceil(3σ)` pixels.
  enum ShadowRenderer {

      /// The Gaussian σ in device pixels.
      static func sigma(radius: Double, transform: AffineTransform3D) -> Double {
          Software.Filters.sigma(radius: radius, transform: transform)
      }

      /// The kernel half-width in pixels.
      static func kernelRadius(sigma: Double) -> Int {
          Int((3 * sigma).rounded(.up))
      }

      /// The shadow's offset in whole device pixels, as software rounds it.
      static func offset(x: Double, y: Double, transform: AffineTransform3D) -> (dx: Int, dy: Int) {
          let origin = transform.apply(to: Point3D(x: 0, y: 0))
          let moved = transform.apply(to: Point3D(x: x, y: y))
          return (Int((moved.x - origin.x).rounded()), Int((moved.y - origin.y).rounded()))
      }
  }
}
