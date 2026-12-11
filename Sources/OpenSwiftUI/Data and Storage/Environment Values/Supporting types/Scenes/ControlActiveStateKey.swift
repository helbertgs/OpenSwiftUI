//
// ControlActiveStateKey.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

private struct ControlActiveStateKey: EnvironmentKey {
  static let defaultValue: ControlActiveState = .inactive
}

extension EnvironmentValues {

  /// The active state of the window of the view: ``ControlActiveState/key`` when it has focus,
  /// ``ControlActiveState/active`` when it is shown without focus, ``ControlActiveState/inactive`` when it is minimized.
  public var controlActiveState: ControlActiveState {
    get { self[ControlActiveStateKey.self] }
    set { self[ControlActiveStateKey.self] = newValue }
  }
}
