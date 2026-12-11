//
// OpenGL+TargetPool.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

extension Rendering.OpenGL {
  /// Reuses framebuffers across frames. They are kept by size and sample count.
  @MainActor
  final class TargetPool {

    private struct Key: Hashable {
      var width: Int
      var height: Int
      var samples: Int
    }

    private let device: any Rendering.OpenGL.Device
    private var free: [Key: [Rendering.OpenGL.ColorTarget]] = [:]

    /// The most idle targets kept per size.
    let limitPerSize: Int

    /// How many targets were created, as opposed to reused.
    private(set) var createdCount = 0

    /// How many idle targets the pool holds.
    var idleCount: Int { free.values.reduce(0) { $0 + $1.count } }

    init(device: any Rendering.OpenGL.Device, limitPerSize: Int = 4) {
      self.device = device
      self.limitPerSize = limitPerSize
    }

    /// An idle target of exactly this size, or a new one.
    func acquire(width: Int, height: Int, samples: Int) throws(RenderingError) -> Rendering.OpenGL.ColorTarget {
      let key = Key(width: width, height: height, samples: samples)
      if var list = free[key], let target = list.popLast() {
        free[key] = list
        return target
      }
      createdCount += 1
      return try Rendering.OpenGL.ColorTarget(device: device, width: width, height: height, samples: samples)
    }

    /// Hands a target back. Targets over the limit are deleted.
    func release(_ target: Rendering.OpenGL.ColorTarget) {
      let key = Key(width: target.width, height: target.height, samples: target.samples)
      var list = free[key] ?? []
      if list.count < limitPerSize { list.append(target) }
      free[key] = list
    }

    func removeAll() {
      free.removeAll()
    }
  }
}
