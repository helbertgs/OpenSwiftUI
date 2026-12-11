//
// OpenGL+Renderer+Fill.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension Rendering.OpenGL.Renderer {

  /// A shading ready to draw: its program, its uniforms and the texture it samples.
  struct Paint {
    var program: Rendering.OpenGL.Program
    var uniforms: ShaderUniforms
    var texture: Rendering.OpenGL.Texture?
  }

  // MARK: Shading

  /// Chooses the program and uniforms for `shading`, scaling its alpha by `opacity`.
  ///
  /// Returns `nil` when nothing should be drawn: a gradient with no valid geometry, or a transform that cannot be inverted.
  /// A shading that is drawn through a texture (`tiledImage`) binds the image to unit 0.
  func paint(
    for shading: GraphicsContext.ResolvedShading, opacity: Double, transform: AffineTransform3D
  ) throws(RenderingError) -> Paint? {
    switch shading {
    case .levels(let levels):
      guard let first = levels.first else {
        return try paint(
          for: .color(Color.Resolved(red: 0, green: 0, blue: 0, opacity: 0)), opacity: opacity,
          transform: transform)
      }
      return try paint(for: first, opacity: opacity, transform: transform)

    case .shader(let shader, let bounds):
      let program = try shaders.program(for: shader.function, usage: .shapeStyle)
      return Paint(
        program: program, uniforms: ShaderUniforms.make(for: shader, bounds: bounds), texture: nil)

    case .gradient(_, let geometry, _):
      guard Software.Paint.isDrawable(geometry), transform.inverted() != nil else { return nil }

    case .tiledImage:
      guard transform.inverted() != nil else { return nil }

    default:
      break
    }
    var (descriptor, uniforms) = try ShaderUniforms.make(
      for: shading, bounds: .zero, transform: transform)
    var texture: Rendering.OpenGL.Texture?
    if case .tiledImage(let image, _, _, _) = shading {
      guard !image.isEmpty else { return nil }
      let (uploaded, prepared) = try textures.texture(for: image)
      uploaded.setSampling(filter: .nearest, wrap: .repeat)
      uniforms.set("uStraightAlpha", .int(prepared.isStraightAlpha ? 1 : 0))
      uniforms.set("uEncodedGray", .int(prepared.isEncodedGray ? 1 : 0))
      texture = uploaded
    }
    if opacity < 1 { Self.scale(&uniforms, by: opacity) }
    return Paint(
      program: try shaders.program(for: descriptor), uniforms: uniforms, texture: texture)
  }

  /// Multiplies the alpha of a built-in program's uniforms.
  private static func scale(_ uniforms: inout ShaderUniforms, by opacity: Double) {
    if case .vec4(let r, let g, let b, let a)? = uniforms["uColor"] {
      uniforms.set("uColor", .vec4(r * opacity, g * opacity, b * opacity, a * opacity))
    }
    if case .vec4Array(var colors)? = uniforms["uColors"] {
      var i = 3
      while i < colors.count {
        colors[i] *= opacity
        i += 4
      }
      uniforms.set("uColors", .vec4Array(colors))
    }
    if uniforms["uTextureTransform"] != nil {
      uniforms.set("uOpacity", .float(opacity))
    }
  }

  // MARK: Fill

  /// Fills `path` under the state's transform.
  func fill(
    _ path: Path, evenOdd: Bool, shading: GraphicsContext.ResolvedShading, antialiased: Bool = true,
    _ state: State
  ) throws(RenderingError) {
    guard let paint = try paint(for: shading, opacity: state.opacity, transform: state.transform)
    else { return }
    let polylines = PathFlattener.Cache.shared.flatten(path, transform: state.transform)
    try fill(polylines: polylines, evenOdd: evenOdd, paint: paint, antialiased: antialiased, state)
  }

  /// Stencil-then-cover: the polylines are drawn as triangle fans into the winding bits, then one quad paints where they are not zero
  /// and clears them.
  func fill(
    polylines: [PathFlattener.Polyline], evenOdd: Bool, paint: Paint, antialiased: Bool = true,
    _ state: State
  ) throws(RenderingError) {
    guard let bounds = Rendering.OpenGL.RendererGeometry.bounds(of: polylines),
      let cover = coverRegion(of: bounds, within: state.clip.region)
    else { return }
    let blend = try fixedFunctionBlend(state.blendMode)
    let fan = Rendering.OpenGL.RendererGeometry.triangleFan(polylines)
    guard !fan.isEmpty else { return }
    let clipMask = state.clip.mask
    if !antialiased { device.setMultisampling(false) }
    defer { if !antialiased { device.setMultisampling(true) } }

    let colorProgram = try shaders.program(for: .color)
    // Pass 1: count winding in bits 0x3F, only where the clip allows.
    var count = Rendering.OpenGL.StencilState()
    count.isEnabled = true
    count.compare = .equal
    count.reference = clipMask
    count.compareMask = clipMask
    count.writeMask = Rendering.OpenGL.StencilBits.winding
    if evenOdd {
      count.front = Rendering.OpenGL.StencilOperations(pass: .invert)
      count.back = Rendering.OpenGL.StencilOperations(pass: .invert)
    } else {
      count.front = Rendering.OpenGL.StencilOperations(pass: .incrementWrap)
      count.back = Rendering.OpenGL.StencilOperations(pass: .decrementWrap)
    }
    submit(
      fan, program: colorProgram, uniforms: ShaderUniforms(), blend: nil, stencil: count,
      scissor: state.clip.region, colorWrite: false)

    // Pass 2: paint where the winding is not zero (and the clip bits are set), and clear the winding bits.
    var coverState = Rendering.OpenGL.StencilState()
    coverState.isEnabled = true
    // GL compares `reference OP stencil`, so "the stencil is greater than the reference" is .less.
    coverState.compare = .less
    coverState.reference = clipMask
    coverState.compareMask = clipMask | Rendering.OpenGL.StencilBits.winding
    coverState.writeMask = Rendering.OpenGL.StencilBits.winding
    coverState.front = Rendering.OpenGL.StencilOperations(pass: .zero)
    coverState.back = Rendering.OpenGL.StencilOperations(pass: .zero)
    submit(
      Rendering.OpenGL.RendererGeometry.quad(cover), program: paint.program, uniforms: paint.uniforms,
      texture: paint.texture,
      blend: blend, stencil: coverState, scissor: state.clip.region)
  }

  /// The whole-pixel rectangle that covers `bounds`, cut to `region`, or `nil` when they do not meet.
  func coverRegion(of bounds: Rect3D, within region: Pixel.Region) -> Rect3D? {
    let x0 = max(Double(region.minX), bounds.minX.rounded(.down))
    let y0 = max(Double(region.minY), bounds.minY.rounded(.down))
    let x1 = min(Double(region.maxX), bounds.maxX.rounded(.up))
    let y1 = min(Double(region.maxY), bounds.maxY.rounded(.up))
    guard x0 < x1, y0 < y1 else { return nil }
    return Rect3D(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
  }

  /// The fixed-function blend state of `mode`. Modes that need the blend program are drawn through a layer before this is called.
  func fixedFunctionBlend(_ mode: GraphicsContext.BlendMode) throws(RenderingError) -> Rendering.OpenGL.BlendState
  {
    switch Rendering.OpenGL.BlendMode.mapping(for: mode) {
    case .state(let state): return state
    case .requiresBlendProgram:
      throw .unsupported("blend mode \(mode.rawValue) needs the blend program")
    }
  }
}
