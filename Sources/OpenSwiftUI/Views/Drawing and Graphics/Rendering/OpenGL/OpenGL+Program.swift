//
// OpenGL+Program.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// A linked OpenGL program that remembers the location of each uniform it was asked about.
  @MainActor
  final class Program {

    /// The OpenGL program id.
    let identifier: Int

    private let driver: any Rendering.OpenGL.ProgramDriver
    private var uniformLocations: [String: Int] = [:]

    init(identifier: Int, driver: any Rendering.OpenGL.ProgramDriver) {
      self.identifier = identifier
      self.driver = driver
    }

    /// Makes this program current.
    func use() {
      driver.use(program: identifier)
    }

    /// The location of the uniform `name`, or `-1` when the program does not use it. The driver is asked once per name.
    func uniformLocation(named name: String) -> Int {
      if let location = uniformLocations[name] {
        return location
      }
      let location = driver.uniformLocation(program: identifier, name: name)
      uniformLocations[name] = location
      return location
    }

    /// Makes this program current and uploads `uniforms`. Names the program does not use are skipped.
    func apply(_ uniforms: ShaderUniforms) {
      use()
      for entry in uniforms.entries {
        let location = uniformLocation(named: entry.name)
        if location >= 0 {
          driver.setUniform(entry.value, at: location)
        }
      }
    }
  }
}
