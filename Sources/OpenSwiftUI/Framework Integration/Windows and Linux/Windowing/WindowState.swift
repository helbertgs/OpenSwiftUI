//
// WindowState.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// What a window system says about one window, kept as a value.
///
/// A window has one `WindowState` and one writer: ``apply(_:)``, fed by the window's event sink. The callbacks of the
/// window system only change this value; the loop reads it once per wake-up, so several callbacks that come together
/// (a resize, a new framebuffer, a new scale) are one change and cost one frame.
package struct WindowState: Equatable, Sendable {
    /// Screen coordinates that fit in one point: 1 where screen coordinates are points, the display scale where they are pixels.
    package var screenCoordinatesPerPoint: Double = 1
    /// The size of the window in screen coordinates, as the window system reports it.
    package var screenSize: Size3D = .zero
    /// The size of the window in points: the size the graph lays out in.
    package var size: Size3D {
        Size3D(
            width: screenSize.width / screenCoordinatesPerPoint,
            height: screenSize.height / screenCoordinatesPerPoint,
        )
    }

    /// The drawable size in pixels.
    package var framebufferSize: (width: Int, height: Int) = (0, 0)
    /// Pixels per point of content.
    package var displayScale: Double = 1
    /// The position of the window in screen coordinates.
    package var position: Point3D = .zero
    package var isFocused = false
    package var isMiniaturized = false
    package var isMaximized = false
    /// The user asked to close the window. The manager closes it; the state does not.
    package var closeRequested = false

    package init() {}

    /// Starts from what the window system reports now.
    package init(_ geometry: WindowGeometry) {
        screenCoordinatesPerPoint = geometry.screenCoordinatesPerPoint
        screenSize = Size3D(width: Double(geometry.width), height: Double(geometry.height))
        framebufferSize = (geometry.framebufferWidth, geometry.framebufferHeight)
        displayScale = geometry.contentScale
        position = Point3D(x: Double(geometry.x), y: Double(geometry.y))
        isFocused = geometry.isFocused
        isMiniaturized = geometry.isMiniaturized
        isMaximized = geometry.isMaximized
    }

    package static func == (lhs: WindowState, rhs: WindowState) -> Bool {
        lhs.screenCoordinatesPerPoint == rhs.screenCoordinatesPerPoint
            && lhs.screenSize == rhs.screenSize
            && lhs.framebufferSize == rhs.framebufferSize && lhs.displayScale == rhs.displayScale
            && lhs.position == rhs.position && lhs.isFocused == rhs.isFocused
            && lhs.isMiniaturized == rhs.isMiniaturized && lhs.isMaximized == rhs.isMaximized
            && lhs.closeRequested == rhs.closeRequested
    }

    /// Writes what one event says.
    ///
    /// - Returns: `true` when the state changed. Repeating a value changes nothing, so it does not make the window dirty.
    @discardableResult
    package mutating func apply(_ event: WindowStateEvent) -> Bool {
        let before = self
        switch event {
        case let .moved(x, y):
            position = Point3D(x: Double(x), y: Double(y))
        case let .resized(width, height):
            screenSize = Size3D(width: Double(width), height: Double(height))
        case let .framebufferResized(width, height):
            framebufferSize = (width, height)
        case let .contentScaleChanged(scale):
            displayScale = scale
        case let .focusChanged(value):
            isFocused = value
        case let .miniaturizedChanged(value):
            isMiniaturized = value
        case let .maximizedChanged(value):
            isMaximized = value
        case .closeRequested:
            closeRequested = true
        case .refreshRequested:
            break
        }
        return self != before
    }
}

// MARK: - Environment

package extension WindowState {
    /// The window has focus and is not minimized.
    var appearsActive: Bool { isFocused && !isMiniaturized }

    var controlActiveState: ControlActiveState {
        if isMiniaturized { return .inactive }
        return isFocused ? .key : .active
    }

    /// Writes into `environment` what the window's content reads from the window (section 11.3 of ADR 0002).
    ///
    /// Position, maximized and the framebuffer size are not environment: they have no key.
    func write(to environment: inout EnvironmentValues) {
        environment.windowSize = size
        environment.displayScale = displayScale
        environment.windowAppearsActive = appearsActive
        environment.appearsActive = appearsActive
        environment.windowAppearsFocused = isFocused && !isMiniaturized
        environment.controlActiveState = controlActiveState
    }

    /// The phase of a scene whose windows are in these states: `.active` if one has focus, `.inactive` if one is shown
    /// and none has focus, `.background` if none is shown (all minimized or closed).
    static func scenePhase(of windows: [WindowState]) -> ScenePhase {
        let shown = windows.filter { !$0.isMiniaturized }
        if shown.contains(where: \.isFocused) { return .active }
        return shown.isEmpty ? .background : .inactive
    }
}
