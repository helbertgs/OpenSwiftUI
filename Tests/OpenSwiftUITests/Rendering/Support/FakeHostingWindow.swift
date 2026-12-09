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
final class FakeHostingWindow : HostingWindow {
    var framebufferSize = (width: 64, height: 48)
    var windowSize = (width: 32, height: 24)
    var contentScaleX: Double? = 2
    var contextFails = false
    private(set) var selections = 0
    private(set) var swaps = 0

    func selectContext() throws(GLFWContextSelectionError) {
        selections += 1
        if contextFails { throw .selectionFailed }
    }

    func swapBuffers() { swaps += 1 }
}
