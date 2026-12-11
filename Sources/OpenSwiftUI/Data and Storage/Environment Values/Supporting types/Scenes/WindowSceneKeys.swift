//
// WindowSceneKeys.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

// The keys that the window modifiers of a scene write (ADR 0002, appendix A) and that the window manager reads. The other
// window keys already exist next to the global ones (`defaultScenePosition`, `defaultSceneWindowPlacement`,
// `defaultSceneIdealSize`, `defaultSceneWindowIdealPlacement`, `windowManagerRole`, `sceneLaunchBehavior`,
// `sceneRestorationBehavior`, `defaultPersistentSystemOverlays`, `defaulScenetWindowLevel`).
//
// A key also reaches the content of the window, which is harmless: no view reads it, and a view that does not read a key
// does not re-evaluate when it changes.

private struct WindowModifierMarksKey: EnvironmentKey {
  static var defaultValue: Set<AnyKeyPath> { [] }
}

private struct WindowDefaultSizeKey: EnvironmentKey {
  static var defaultValue: Size3D? { nil }
}

private struct WindowResizabilityKey: EnvironmentKey {
  static var defaultValue: WindowResizability? { nil }
}

private struct WindowStyleKey: EnvironmentKey {
  static var defaultValue: (any WindowStyle)? { nil }
  static func _valuesEqual(_ lhs: (any WindowStyle)?, _ rhs: (any WindowStyle)?) -> Bool {
    switch (lhs, rhs) {
    case (nil, nil): true
    case (let l?, let r?): type(of: l) == type(of: r)
    default: false
    }
  }
}

private struct WindowToolbarStyleKey: EnvironmentKey {
  static var defaultValue: (any WindowToolbarStyle)? { nil }
  static func _valuesEqual(_ lhs: (any WindowToolbarStyle)?, _ rhs: (any WindowToolbarStyle)?)
    -> Bool
  {
    switch (lhs, rhs) {
    case (nil, nil): true
    case (let l?, let r?): type(of: l) == type(of: r)
    default: false
    }
  }
}

private struct WindowToolbarLabelStyleKey: EnvironmentKey {
  static var defaultValue: ToolbarLabelStyle? { nil }
}

extension EnvironmentValues {

  /// The keys an outer window modifier already wrote. The outermost modifier of a key wins, as in SwiftUI, so an inner one
  /// that finds its key here does not write.
  package var windowModifierMarks: Set<AnyKeyPath> {
    get { self[WindowModifierMarksKey.self] }
    set { self[WindowModifierMarksKey.self] = newValue }
  }

  /// The size a window opens with, in points (`defaultSize`). `nil` when the scene gave none.
  package var windowDefaultSize: Size3D? {
    get { self[WindowDefaultSizeKey.self] }
    set { self[WindowDefaultSizeKey.self] = newValue }
  }

  /// How the user can resize a window (`windowResizability`).
  package var windowResizability: WindowResizability? {
    get { self[WindowResizabilityKey.self] }
    set { self[WindowResizabilityKey.self] = newValue }
  }

  /// The style of a window (`windowStyle`).
  package var windowStyle: (any WindowStyle)? {
    get { self[WindowStyleKey.self] }
    set { self[WindowStyleKey.self] = newValue }
  }

  /// The style of the window toolbar (`windowToolbarStyle`). Only stored: there is no toolbar yet.
  package var windowToolbarStyle: (any WindowToolbarStyle)? {
    get { self[WindowToolbarStyleKey.self] }
    set { self[WindowToolbarStyleKey.self] = newValue }
  }

  /// The label style of the window toolbar (`windowToolbarLabelStyle`). Only stored: there is no toolbar yet.
  package var windowToolbarLabelStyle: ToolbarLabelStyle? {
    get { self[WindowToolbarLabelStyleKey.self] }
    set { self[WindowToolbarLabelStyleKey.self] = newValue }
  }
}
