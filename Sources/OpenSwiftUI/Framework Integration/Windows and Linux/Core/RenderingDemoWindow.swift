//
// RenderingDemoWindow.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// Opens a window that shows one fixed display list, until the view graph exists (F9).
enum RenderingDemoWindow {
    /// Opens the window and runs the frame loop until it is closed.
    ///
    /// - Throws: When GLFW cannot start or cannot create an OpenGL 3.3 context.
    @MainActor
    static func run(_ list: DisplayList, size: Size3D, title: String) throws {
        let window = try _Window(frame: Rect3D(x: 0, y: 0, width: size.width, height: size.height))
        window.title = title
        let host = _HostingView(rootView: EmptyView(), frame: window.frame)
        window.contentView = host
        host.render(list)
        window.makeKeyAndOrderFront(nil)
        Application.shared.windowLoop.add(window)
        Application.shared.run()
    }
}
