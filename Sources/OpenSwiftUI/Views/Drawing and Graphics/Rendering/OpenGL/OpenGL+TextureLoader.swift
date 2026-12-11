//
// OpenGL+TextureLoader.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// Turns pixels into what the GPU wants.
  enum TextureLoader {

    /// The bytes and layout to upload.
    struct Prepared: Equatable, Sendable {
      var width: Int
      var height: Int
      var format: Rendering.OpenGL.TextureFormat
      var swizzle: Rendering.OpenGL.TextureSwizzle
      var bytes: [UInt8]
      /// Whether the color channels hold straight (not premultiplied) alpha.
      var isStraightAlpha: Bool
      /// Whether the red channel holds sRGB-encoded gray, which the shader must decode.
      var isEncodedGray: Bool
    }

    /// Prepares an image.
    ///
    /// - `rgba8Premultiplied`: software stores `encode(straight) * alpha`. The loader divides by alpha again, so the hardware's sRGB decode
    ///   yields the straight linear color and the shader multiplies by alpha.
    /// - `gray8` and `alpha8`: one `R8` byte with a swizzle.
    static func prepare(_ image: GraphicsImage) -> Prepared {
      switch image.pixelFormat {
      case .gray8:
        return Prepared(
          width: image.width, height: image.height, format: .r8, swizzle: .gray, bytes: image.pixels,
          isStraightAlpha: false, isEncodedGray: true)
      case .alpha8:
        return Prepared(
          width: image.width, height: image.height, format: .r8, swizzle: .alpha, bytes: image.pixels,
          isStraightAlpha: false, isEncodedGray: false)
      case .rgba8Premultiplied:
        return Prepared(
          width: image.width, height: image.height, format: .srgba8, swizzle: .identity,
          bytes: straight(image.pixels), isStraightAlpha: true, isEncodedGray: false)
      }
    }

    /// The bytes of premultiplied pixels with color divided by alpha.
    static func straight(_ premultiplied: [UInt8]) -> [UInt8] {
      var out = premultiplied
      var i = 0
      while i + 3 < out.count {
        let a = Int(out[i + 3])
        if a == 0 {
          out[i] = 0
          out[i + 1] = 0
          out[i + 2] = 0
        } else if a != 255 {
          for c in 0..<3 { out[i + c] = UInt8(min(255, (Int(out[i + c]) * 255 + a / 2) / a)) }
        }
        i += 4
      }
      return out
    }
  }
}
