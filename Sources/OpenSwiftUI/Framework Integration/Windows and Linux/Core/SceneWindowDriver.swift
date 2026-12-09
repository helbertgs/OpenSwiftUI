//
// SceneWindowDriver.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// What a window does when a scene does not give it a size.
enum SceneWindowDriverDefaults {
    static let size = Size3D(width: 800, height: 600)
}

/// Creates the windows that show the hosts of the scenes. A seam: tests use a driver that makes no GLFW window.
@MainActor
protocol SceneWindowDriver {

    /// Creates a window `size` big, titled `title`, showing `host`.
    func makeWindow(title: String, size: Size3D, host: _View) throws -> any WindowLoopWindow
}

/// Creates real GLFW windows (``_Window``).
@MainActor
struct GLFWSceneWindowDriver : SceneWindowDriver {

    func makeWindow(title: String, size: Size3D, host: _View) throws -> any WindowLoopWindow {
        let window = try _Window(frame: Rect3D(origin: .zero, size: size))
        window.title = title
        window.contentView = host
        window.makeKeyAndOrderFront(nil)
        return window
    }
}

extension AppSceneGraph {

    /// Creates the window of the scene, shows the host in it, and puts it in `loop`.
    ///
    /// The size is the scene's (`defaultSize`) or ``SceneWindowDriverDefaults/size``. A scene without a host opens
    /// nothing. A window that cannot be created is reported on standard error and skipped.
    ///
    /// - Returns: The windows that were opened.
    @discardableResult
    func openWindows(using driver: any SceneWindowDriver, in loop: WindowLoopCoordinator) -> [any WindowLoopWindow] {
        guard let host = outputs.host else { return [] }
        let size = outputs.size.wrappedValue
        let frame = (size.width > 0 && size.height > 0) ? size : SceneWindowDriverDefaults.size
        let title = outputs.title.wrappedValue?._resolveTitle() ?? ""
        do {
            let window = try driver.makeWindow(title: title, size: frame, host: host)
            loop.add(window)
            return [window]
        } catch {
            FileHandle.standardError.write(Data("OpenSwiftUI: the window could not be opened: \(error)\n".utf8))
            return []
        }
    }
}
