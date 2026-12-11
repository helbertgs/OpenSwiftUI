//
// WindowTypes.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

// Neutral types of the window-system port (ADR 0002, section 5.5). Nothing here mentions GLFW:
// the adapter converts to and from its own types, and everything is `Int`, `Double` or `Bool`.

/// An opaque identifier for a window of a ``WindowSystem``.
package struct WindowHandle: Hashable, Sendable {
    package let id: Int

    package init(id: Int) {
        self.id = id
    }
}

/// What the window system needs to create a window. The hints are applied before the window exists.
package struct WindowRequest: Equatable, Sendable {
    package var title: String
    /// The size, in screen coordinates.
    package var width: Int
    package var height: Int
    /// The initial position in screen coordinates, or `nil` to let the system place the window.
    package var x: Int?
    package var y: Int?
    /// The monitor to open on (`DisplayInfo.id`), or `nil` for the primary one.
    package var displayID: Int?
    package var isVisible: Bool
    package var isDecorated: Bool
    package var isResizable: Bool
    package var isFloating: Bool
    package var isTransparent: Bool
    /// Multisampling, stencil depth and color space the renderer needs from the surface.
    package var samples: Int
    package var stencilBits: Int
    package var sRGB: Bool

    package init(
        title: String = "",
        width: Int = 800,
        height: Int = 600,
        x: Int? = nil,
        y: Int? = nil,
        displayID: Int? = nil,
        isVisible: Bool = false,
        isDecorated: Bool = true,
        isResizable: Bool = true,
        isFloating: Bool = false,
        isTransparent: Bool = false,
        samples: Int = 4,
        stencilBits: Int = 8,
        sRGB: Bool = true,
    ) {
        self.title = title
        self.width = width
        self.height = height
        self.x = x
        self.y = y
        self.displayID = displayID
        self.isVisible = isVisible
        self.isDecorated = isDecorated
        self.isResizable = isResizable
        self.isFloating = isFloating
        self.isTransparent = isTransparent
        self.samples = samples
        self.stencilBits = stencilBits
        self.sRGB = sRGB
    }
}

/// A boolean attribute of a window that can change after it was created.
package enum WindowAttribute: Hashable, Sendable {
    case visible
    case decorated
    case resizable
    case floating
    case maximized
    case miniaturized
    case focused
}

/// A snapshot of a window as the window system sees it. Sizes are in screen coordinates.
package struct WindowGeometry: Equatable, Sendable {
    package var x: Int
    package var y: Int
    package var width: Int
    package var height: Int
    /// The drawable size, in pixels.
    package var framebufferWidth: Int
    package var framebufferHeight: Int
    /// Pixels per point of content (1 on a standard display, 1.5 at 150 %).
    package var contentScale: Double
    /// How many screen coordinates one point covers: the content scale where screen coordinates are pixels (Windows, X11), 1 where they are points (macOS).
    package var screenCoordinatesPerPoint: Double
    package var isVisible: Bool
    package var isDecorated: Bool
    package var isResizable: Bool
    package var isFloating: Bool
    package var isMaximized: Bool
    package var isMiniaturized: Bool
    package var isFocused: Bool

    package init(
        x: Int = 0,
        y: Int = 0,
        width: Int = 0,
        height: Int = 0,
        framebufferWidth: Int = 0,
        framebufferHeight: Int = 0,
        contentScale: Double = 1,
        screenCoordinatesPerPoint: Double = 1,
        isVisible: Bool = false,
        isDecorated: Bool = true,
        isResizable: Bool = true,
        isFloating: Bool = false,
        isMaximized: Bool = false,
        isMiniaturized: Bool = false,
        isFocused: Bool = false,
    ) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.framebufferWidth = framebufferWidth
        self.framebufferHeight = framebufferHeight
        self.contentScale = contentScale
        self.screenCoordinatesPerPoint = screenCoordinatesPerPoint
        self.isVisible = isVisible
        self.isDecorated = isDecorated
        self.isResizable = isResizable
        self.isFloating = isFloating
        self.isMaximized = isMaximized
        self.isMiniaturized = isMiniaturized
        self.isFocused = isFocused
    }
}

/// A monitor.
package struct DisplayInfo: Equatable, Sendable {
    package var id: Int
    package var name: String
    /// The monitor's position and size, in screen coordinates.
    package var x: Int
    package var y: Int
    package var width: Int
    package var height: Int
    /// The area not covered by the task bar or the menu bar.
    package var workAreaX: Int
    package var workAreaY: Int
    package var workAreaWidth: Int
    package var workAreaHeight: Int
    package var contentScale: Double
    /// How many screen coordinates one point covers on this monitor (see ``WindowGeometry/screenCoordinatesPerPoint``).
    package var screenCoordinatesPerPoint: Double
    package var isPrimary: Bool

    package init(
        id: Int,
        name: String = "",
        x: Int = 0,
        y: Int = 0,
        width: Int,
        height: Int,
        workAreaX: Int? = nil,
        workAreaY: Int? = nil,
        workAreaWidth: Int? = nil,
        workAreaHeight: Int? = nil,
        contentScale: Double = 1,
        screenCoordinatesPerPoint: Double = 1,
        isPrimary: Bool = false,
    ) {
        self.id = id
        self.name = name
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.workAreaX = workAreaX ?? x
        self.workAreaY = workAreaY ?? y
        self.workAreaWidth = workAreaWidth ?? width
        self.workAreaHeight = workAreaHeight ?? height
        self.contentScale = contentScale
        self.screenCoordinatesPerPoint = screenCoordinatesPerPoint
        self.isPrimary = isPrimary
    }
}

/// The pointer shapes a window can ask for (`pointerStyle`).
package enum CursorStyle: Hashable, Sendable {
    case arrow
    case iBeam
    case crosshair
    case pointingHand
    case resizeHorizontal
    case resizeVertical
    case notAllowed
}

extension WindowRequest {
    /// Asks for the surface a renderer needs.
    mutating func apply(_ requirements: RenderRequirements) {
        samples = requirements.samples
        stencilBits = requirements.stencilBits
        sRGB = requirements.sRGB
    }
}
