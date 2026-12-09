//
// GLChecks+Hosting.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenGLFW
import OpenSpatial
@testable import OpenSwiftUI

/// A hidden GLFW window used as the surface of a `_HostingView`.
@MainActor
final class HiddenHostingWindow : HostingWindow {
    let pointer: OpaquePointer
    var swapCount = 0

    init(width: Int, height: Int) throws(GLFWPlatform.Error) {
        try GLFWPlatform.shared.acquire()
        do throws(GLFWPlatform.Error) {
            pointer = try GLFWPlatform.shared.createWindow(width: width, height: height, title: "HostingView", visible: false)
            try GLFWPlatform.shared.makeCurrent(pointer)
        } catch {
            GLFWPlatform.shared.release()
            throw error
        }
    }

    func destroy(resources: [any GLWindowResources]) {
        GLFWWindowTeardown().destroy(pointer, resources: resources)
        GLFWPlatform.shared.release()
    }

    func selectContext() throws(GLFWContextSelectionError) { try _Window.contextSelector.select(pointer) }
    func swapBuffers() { swapCount += 1; glfwSwapBuffers(pointer) }

    var framebufferSize: (width: Int, height: Int) {
        var w: Int32 = 0, h: Int32 = 0
        glfwGetFramebufferSize(pointer, &w, &h)
        return (Int(w), Int(h))
    }

    var windowSize: (width: Int, height: Int) {
        var w: Int32 = 0, h: Int32 = 0
        glfwGetWindowSize(pointer, &w, &h)
        return (Int(w), Int(h))
    }

    var contentScaleX: Double? {
        var x: Float = 0, y: Float = 0
        glfwGetWindowContentScale(pointer, &x, &y)
        return x > 0 ? Double(x) : nil
    }
}

extension GLChecks {

    /// A `_HostingView` renders a list into a hidden window, and the pixels match software at the window's scale. Then the
    /// framebuffer is resized and the next frame has the new size.
    static func hostingView() throws -> [String] {
        let window = try HiddenHostingWindow(width: 64, height: 64)
        var problems: [String] = []
        let host = _HostingView(rootView: EmptyView(), frame: Rect3D(x: 0, y: 0, width: 64, height: 64))
        host.surfaceOverride = window
        host.viewDidMoveToWindow()
        let scale = host.displayScale
        let list = GraphicsContext.record(size: Size3D(width: 64, height: 64)) { context in
            context.fill(Path(roundedRect: Rect3D(x: 6, y: 6, width: 50, height: 30), cornerRadius: 8), with: .color(.blue))
            context.stroke(Path(ellipseIn: Rect3D(x: 14, y: 20, width: 36, height: 36)), with: .color(.orange), lineWidth: 3)
        }
        host.render(list)
        if !host.needsDisplay { problems.append("render(_:) did not mark the view") }
        host.display()
        if host.frameCount != 1 || window.swapCount != 1 { problems.append("frames \(host.frameCount), swaps \(window.swapCount)") }
        if let error = host.lastError { problems.append("error \(error)") }
        host.display()
        if host.frameCount != 1 { problems.append("a clean view drew again") }

        let size = Size3D(width: 64, height: 64)
        let pixels = host.renderer!.readPixels()!
        let software = try Software.Renderer.render(list, size: size, scale: scale)
        let report = PixelComparison.compare(pixels.bytes, software.bytes, width: software.width, height: software.height, tolerance: 2)
        var total = 0
        for i in 0..<pixels.bytes.count { total += abs(Int(pixels.bytes[i]) - Int(software.bytes[i])) }
        let mean = Double(total) / Double(pixels.bytes.count)
        print("HOSTING scale \(scale) framebuffer \(window.framebufferSize) mean difference \(mean) differing \(report.differingPixelCount)")
        if mean > 2 || pixels.width != window.framebufferSize.width { problems.append("pixels differ from software: mean \(mean), \(report)") }

        GLFWFramebufferResize.framebufferSizeChanged(width: 96, height: 80, on: host)
        if host.renderer!.pixelSize != (96, 80) { problems.append("target not resized: \(host.renderer!.pixelSize)") }
        host.display()
        if host.frameCount != 2 { problems.append("resize did not invalidate") }
        if host.renderer!.readPixels()?.width != 96 { problems.append("resized frame has width \(String(describing: host.renderer!.readPixels()?.width))") }

        window.destroy(resources: host.windowResources)
        return problems
    }
}
