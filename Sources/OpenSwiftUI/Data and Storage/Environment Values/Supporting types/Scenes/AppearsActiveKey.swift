//
// AppearsActiveKey.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

private struct AppearsActiveKey: EnvironmentKey {
  static let defaultValue: Bool = false
}

extension EnvironmentValues {

  /// A Boolean value that indicates whether the window of the view appears active: it has focus and is not minimized.
  ///
  /// Use it to dim what should look inactive when the window is in the background.
  public var appearsActive: Bool {
    get { self[AppearsActiveKey.self] }
    set { self[AppearsActiveKey.self] = newValue }
  }
}
