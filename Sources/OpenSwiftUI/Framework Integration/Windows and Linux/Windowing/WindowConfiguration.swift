//
// WindowConfiguration.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// What a scene asks of one window, resolved from the environment of its ``SceneEntry``.
///
/// The window manager reads this value, never the environment. The fields that matter only when the window is created
/// (`size`, `position`) apply once; the live ones (`title`, `minSize`, `maxSize`, `isResizable`, `isDecorated`,
/// `isFloating`) are applied again when the configuration changes, and only the part that differs is sent to the window.
struct WindowConfiguration: Equatable, Sendable {
    /// How big the window opens.
    enum SizeRule: Equatable, Sendable {
        /// This many points (`defaultSize`).
        case points(Size3D)
        /// As big as its content wants. Without a measure the manager falls back to a default size.
        case content
    }

    /// Where the window opens.
    enum PositionRule: Equatable, Sendable {
        /// Centered on the monitor.
        case centered
        /// At this point of the usable area of the monitor, as a fraction of its size (`defaultPosition`).
        case unit(UnitPoint)
    }

    var title: String
    var size: SizeRule
    var position: PositionRule
    /// The smallest size the user can give the window, in points.
    var minSize: Size3D?
    /// The largest size the user can give the window, in points.
    var maxSize: Size3D?
    /// Whether the user can resize the window. False when the minimum and the maximum are the same.
    var isResizable: Bool
    var isDecorated: Bool
    var isFloating: Bool
    var launch: SceneLaunchBehavior.Role
    var restoration: SceneRestorationBehavior.Role
}

extension WindowConfiguration {
    /// Resolves the configuration of `entry` from its environment.
    init(_ entry: SceneEntry) {
        let environment = entry.environment
        let marks = environment.windowModifierMarks

        title = entry.title?._resolveTitle() ?? ""

        // `defaultSize` is the size in points; without it the window is as big as its content.
        if let size = environment.windowDefaultSize, size.width > 0, size.height > 0 {
            self.size = .points(size)
        } else {
            size = .content
        }

        // The key has a default value that is also a valid position, so only a modifier that wrote it counts.
        if marks.contains(\EnvironmentValues.defaultScenePosition) {
            position = .unit(environment.defaultScenePosition)
        } else {
            position = .centered
        }

        // `windowResizability`: a window sized by its content (`.contentSize`) cannot be resized; one with a minimum
        // (`.contentMinSize`, the default for windows) can grow but not shrink below its content.
        let role = environment.windowResizability?.role ?? .automatic
        var minSize: Size3D?
        var maxSize: Size3D?
        var isResizable = true
        if case let .points(points) = size {
            switch role {
            case .contentSize:
                minSize = points
                maxSize = points
                isResizable = false
            case .contentMinSize, .automatic:
                minSize = nil
            @unknown default:
                break
            }
        } else if role == .contentSize {
            isResizable = false
        }
        self.minSize = minSize
        self.maxSize = maxSize
        self.isResizable = isResizable

        // The title bar is the decoration. `hiddenTitleBar` and hidden system overlays remove it.
        let hidesTitleBar = environment.windowStyle is HiddenTitleBarWindowStyle
        let hidesOverlays = environment.defaultPersistentSystemOverlays == .hidden
        isDecorated = !(hidesTitleBar || hidesOverlays)

        isFloating = environment.defaulScenetWindowLevel == .floating
        launch = environment.sceneLaunchBehavior.role
        restoration = environment.sceneRestorationBehavior.role
    }
}

extension WindowConfiguration {
    /// The size a window opens with when its content measures nothing.
    static let fallbackSize = Size3D(width: 800, height: 600)

    /// The size, in points, the window opens with.
    ///
    /// With `defaultSize` it is that size. Without it, it is the ideal size of the content (as in SwiftUI), kept between
    /// the smallest and the largest size the content takes, then limited to the visible area of the monitor and to the
    /// limits of the configuration. Only a content that measures zero opens at ``fallbackSize``.
    ///
    /// - Parameters:
    ///   - content: The graph of the window's root view.
    ///   - visibleArea: The usable area of the monitor the window opens on, if known.
    @MainActor
    func initialSize(content: ViewGraph?, visibleArea: Size3D? = nil) -> Size3D {
        var result: Size3D
        switch size {
        case let .points(points):
            result = points
        case .content:
            let ideal = content?.idealSize() ?? .zero
            guard ideal.width > 0, ideal.height > 0, let content else { return Self.fallbackSize }
            let minimum = content.minimumSize()
            let maximum = content.maximumSize()
            result = Size3D(
                width: Self.clamp(ideal.width, minimum.width, maximum.width),
                height: Self.clamp(ideal.height, minimum.height, maximum.height),
            )
        }
        if let minSize {
            result = Size3D(
                width: max(result.width, minSize.width), height: max(result.height, minSize.height),
            )
        }
        if let maxSize {
            result = Size3D(
                width: min(result.width, maxSize.width), height: min(result.height, maxSize.height),
            )
        }
        if let visibleArea, visibleArea.width > 0, visibleArea.height > 0 {
            result = Size3D(
                width: min(result.width, visibleArea.width), height: min(result.height, visibleArea.height),
            )
        }
        return result
    }

    /// `value` between `low` and `high`, ignoring a bound that is not a finite number.
    private static func clamp(_ value: Double, _ low: Double, _ high: Double) -> Double {
        var result = value
        if low.isFinite { result = max(result, low) }
        if high.isFinite { result = min(result, high) }
        return result
    }
}
