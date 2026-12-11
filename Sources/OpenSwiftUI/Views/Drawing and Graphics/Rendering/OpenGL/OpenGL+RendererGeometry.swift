//
// OpenGL+RendererGeometry.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension Rendering.OpenGL {
  /// Pure geometry for the GL backend: the projection and the vertex lists.
  enum RendererGeometry {

    /// The y-down orthographic projection that maps device pixels `(0, 0)...(width, height)` to NDC `(-1, 1)...(1, -1)`.
    ///
    /// The matrix is column-major, as `glUniformMatrix4fv` reads it. `originX` and `originY` move the device point that lands at `(-1, 1)`,
    /// for a target that covers only part of the device space.
    static func orthographicProjection(
      width: Double, height: Double, originX: Double = 0, originY: Double = 0
    ) -> [Double] {
      let w = max(width, 1)
      let h = max(height, 1)
      return [
        2 / w, 0, 0, 0,
        0, -2 / h, 0, 0,
        0, 0, -1, 0,
        -1 - 2 * originX / w, 1 + 2 * originY / h, 0, 1,
      ]
    }

    /// Applies a column-major 4×4 matrix to a point, as the vertex shader does.
    static func project(_ point: Point3D, with matrix: [Double]) -> Point3D {
      Point3D(
        x: matrix[0] * point.x + matrix[4] * point.y + matrix[12],
        y: matrix[1] * point.x + matrix[5] * point.y + matrix[13])
    }

    /// Two triangles for a rectangle, each vertex `x, y, u, v`. `uv` is `(u0, v0, u1, v1)` for the top-left and bottom-right corners.
    static func quad(_ rect: Rect3D, uv: (Double, Double, Double, Double) = (0, 0, 1, 1)) -> [Float] {
      let x0 = Float(rect.minX)
      let y0 = Float(rect.minY)
      let x1 = Float(rect.maxX)
      let y1 = Float(rect.maxY)
      let u0 = Float(uv.0)
      let v0 = Float(uv.1)
      let u1 = Float(uv.2)
      let v1 = Float(uv.3)
      return [
        x0, y0, u0, v0, x1, y0, u1, v0, x0, y1, u0, v1,
        x1, y0, u1, v0, x1, y1, u1, v1, x0, y1, u0, v1,
      ]
    }

    /// Triangles that fan out from the first point of each polyline, for the stencil pass. Texture coordinates are zero.
    static func triangleFan(_ polylines: [PathFlattener.Polyline]) -> [Float] {
      var out: [Float] = []
      for polyline in polylines {
        let points = polyline.points
        guard points.count >= 3 else { continue }
        out.reserveCapacity(out.count + (points.count - 2) * 12)
        let a = points[0]
        for i in 1..<(points.count - 1) {
          for p in [a, points[i], points[i + 1]] {
            out.append(Float(p.x))
            out.append(Float(p.y))
            out.append(0)
            out.append(0)
          }
        }
      }
      return out
    }

    /// The device-space bounds of some polylines, or `nil` when there are no points.
    static func bounds(of polylines: [PathFlattener.Polyline]) -> Rect3D? {
      var minX = Double.infinity
      var minY = Double.infinity
      var maxX = -Double.infinity
      var maxY = -Double.infinity
      for polyline in polylines {
        for p in polyline.points where p.x.isFinite && p.y.isFinite {
          minX = min(minX, p.x)
          maxX = max(maxX, p.x)
          minY = min(minY, p.y)
          maxY = max(maxY, p.y)
        }
      }
      guard minX <= maxX, minY <= maxY else { return nil }
      return Rect3D(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
  }
}
