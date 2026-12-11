//
// FakeHostingWindow.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI

/// A window surface that records what the host asks of it.
@MainActor
final class FakeHostingWindow: HostingWindow {
    var framebufferSize = (width: 64, height: 48)
    var windowSize = (width: 32, height: 24)
    var contentScaleX: Double? = 2
    var contextFails = false
    private(set) var selections = 0
    private(set) var swaps = 0

    var pixelSize: (width: Int, height: Int) { framebufferSize }
    private(set) var swapInterval: Int?

    func makeCurrent() throws(RenderingError) {
        selections += 1
        if contextFails { throw .surfaceUnavailable("context") }
    }

    func present() { swaps += 1 }
    func setSwapInterval(_ interval: Int) { swapInterval = interval }
}
