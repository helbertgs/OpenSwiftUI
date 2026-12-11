//
// DisplayProxyTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("DisplayProxy")
struct DisplayProxyTests {
    @Test func `bounds come from the monitor rectangle`() {
        let proxy = DisplayProxy(DisplayInfo(id: 1, x: 100, y: 50, width: 1920, height: 1080))
        #expect(proxy.bounds == Rect3D(origin: Point3D(x: 100, y: 50), size: Size3D(width: 1920, height: 1080)))
    }

    @Test func `visible rect comes from the work area`() {
        let proxy = DisplayProxy(DisplayInfo(id: 1, x: 0, y: 0, width: 1920, height: 1080, workAreaX: 0, workAreaY: 40, workAreaWidth: 1920, workAreaHeight: 1000))
        #expect(proxy.visibleRect == Rect3D(origin: Point3D(x: 0, y: 40), size: Size3D(width: 1920, height: 1000)))
        #expect(proxy.visibleRect != proxy.bounds)
    }

    @Test func `visible rect is the whole monitor without A work area`() {
        let proxy = DisplayProxy(DisplayInfo(id: 1, width: 800, height: 600))
        #expect(proxy.visibleRect == proxy.bounds)
    }

    @Test func `safe area is zero on the desktop`() {
        #expect(DisplayProxy(DisplayInfo(id: 1, width: 800, height: 600)).safeAreaInsets == EdgeInsets())
    }
}
