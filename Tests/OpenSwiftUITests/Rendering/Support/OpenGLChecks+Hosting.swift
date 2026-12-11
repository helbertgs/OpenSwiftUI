//
// OpenGLChecks+Hosting.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
@testable import OpenSwiftUI

/// A hidden window used as the surface of a `_HostingView`.
@MainActor
final class HiddenHostingWindow: HostingWindow {
    let handle: WindowHandle
    var swapCount = 0
    private let platform = Windowing.GLFW.Platform.shared

    init(width: Int, height: Int) throws(Windowing.GLFW.Platform.Error) {
        try platform.acquire()
        do throws(Windowing.GLFW.Platform.Error) {
            handle = try platform.createWindow(WindowRequest(title: "HostingView", width: width, height: height, isVisible: false))
            platform.makeCurrent(handle)
        } catch {
            platform.release()
            throw error
        }
    }

    func destroy(resources: [any Rendering.OpenGL.WindowResources]) {
        platform.destroy(handle, resources: resources)
        platform.release()
    }

    func makeCurrent() throws(RenderingError) {
        do throws(Windowing.GLFW.Platform.Error) { try platform.select(handle) } catch { throw .surfaceUnavailable("context") }
    }

    var pixelSize: (width: Int, height: Int) { framebufferSize }
    func present() { swapCount += 1; platform.system.swapBuffers(of: handle) }
    func setSwapInterval(_ interval: Int) { platform.system.setSwapInterval(interval) }

    var framebufferSize: (width: Int, height: Int) {
        let g = platform.system.geometry(of: handle)
        return (g.framebufferWidth, g.framebufferHeight)
    }

    var windowSize: (width: Int, height: Int) {
        let g = platform.system.geometry(of: handle)
        return (g.width, g.height)
    }

    var contentScaleX: Double? {
        let scale = platform.system.geometry(of: handle).contentScale
        return scale > 0 ? scale : nil
    }
}

extension OpenGLChecks {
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
        let pixels = (host.renderer as! Rendering.OpenGL.Renderer).readPixels()!
        let software = try Software.Renderer.render(list, size: size, scale: scale)
        let report = PixelComparison.compare(pixels.bytes, software.bytes, width: software.width, height: software.height, tolerance: 2)
        var total = 0
        for i in 0 ..< pixels.bytes.count { total += abs(Int(pixels.bytes[i]) - Int(software.bytes[i])) }
        let mean = Double(total) / Double(pixels.bytes.count)
        print("HOSTING scale \(scale) framebuffer \(window.framebufferSize) mean difference \(mean) differing \(report.differingPixelCount)")
        if mean > 2 || pixels.width != window.framebufferSize.width { problems.append("pixels differ from software: mean \(mean), \(report)") }

        Windowing.GLFW.FramebufferResize.framebufferSizeChanged(width: 96, height: 80, on: host)
        if (host.renderer as! Rendering.OpenGL.Renderer).pixelSize != (96, 80) { problems.append("target not resized: \((host.renderer as! Rendering.OpenGL.Renderer).pixelSize)") }
        host.display()
        if host.frameCount != 2 { problems.append("resize did not invalidate") }
        if (host.renderer as! Rendering.OpenGL.Renderer).readPixels()?.width != 96 { problems.append("resized frame has width \(String(describing: (host.renderer as! Rendering.OpenGL.Renderer).readPixels()?.width))") }

        window.destroy(resources: host.windowResources)
        return problems
    }
}
