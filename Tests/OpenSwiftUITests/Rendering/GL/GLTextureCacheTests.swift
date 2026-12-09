//
// GLTextureCacheTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
@testable import OpenSwiftUI

@MainActor
@Suite("GLTextureCache")
struct GLTextureCacheTests {

    private func image(_ width: Int = 2, _ height: Int = 2, format: Pixel.Format = .rgba8Premultiplied, fill: UInt8 = 200) -> GraphicsImage {
        GraphicsImage(width: width, height: height, pixelFormat: format, pixels: [UInt8](repeating: fill, count: width * height * format.bytesPerPixel))
    }

    @Test func sameImageUploadsOnce() throws {
        let device = FakeGLDevice()
        let cache = GLTextureCache(device: device)
        let picture = image()
        let a = try cache.texture(for: picture)
        let b = try cache.texture(for: picture)
        #expect(a.texture === b.texture)
        #expect(cache.uploadCount == 1)
        _ = try cache.texture(for: image())
        #expect(cache.uploadCount == 2)
        #expect(cache.count == 2)
    }

    @Test func grayAndAlphaUploadAsR8WithASwizzle() throws {
        let device = FakeGLDevice()
        let cache = GLTextureCache(device: device)
        _ = try cache.texture(for: image(format: .gray8))
        _ = try cache.texture(for: image(format: .alpha8))
        _ = try cache.texture(for: image())
        let allocations = device.calls.compactMap { call -> (GLTextureFormat, GLTextureSwizzle)? in
            if case .allocate(_, _, _, let format, let swizzle, _) = call { (format, swizzle) } else { nil }
        }
        #expect(allocations.map(\.0) == [.r8, .r8, .srgba8])
        #expect(allocations.map(\.1) == [.gray, .alpha, .identity])
    }

    @Test func preparingStraightensAlphaAndKeepsOpaquePixels() {
        // premultiplied sRGB bytes: (100, 50, 0) at alpha 128 -> straight (199, 100, 0); an opaque pixel stays; alpha 0 clears.
        let straight = GLTextureLoader.straight([100, 50, 0, 128, 10, 20, 30, 255, 9, 9, 9, 0])
        #expect(straight == [199, 100, 0, 128, 10, 20, 30, 255, 0, 0, 0, 0])
        let prepared = GLTextureLoader.prepare(image(format: .gray8))
        #expect(prepared.isEncodedGray && !prepared.isStraightAlpha)
        #expect(GLTextureLoader.prepare(image()).isStraightAlpha)
    }

    @Test func imageLargerThanTheDeviceLimitThrows() {
        let device = FakeGLDevice()
        device.maxTextureSize = 8
        let cache = GLTextureCache(device: device)
        #expect(throws: RenderingError.textureTooLarge(width: 16, height: 4)) { _ = try cache.texture(for: image(16, 4)) }
        #expect(cache.count == 0)
    }

    @Test func atlasPageIsUploadedOnceAndUpdatedWhenItsGenerationGrows() throws {
        let device = FakeGLDevice()
        let cache = GLTextureCache(device: device)
        var atlas = Font.Atlas(face: 1, pixelSize: 12)
        var glyph = Font.Glyph(index: 5)
        glyph.width = 3; glyph.height = 3; glyph.bitmap = [UInt8](repeating: 255, count: 9)
        atlas.add(glyph: glyph)
        let first = try cache.texture(for: atlas.pages[0])
        let again = try cache.texture(for: atlas.pages[0])
        #expect(first === again)
        #expect(cache.uploadCount == 1)
        glyph.index = 6
        atlas.add(glyph: glyph)
        let updated = try cache.texture(for: atlas.pages[0])
        #expect(updated === first)
        #expect(cache.uploadCount == 2)
        #expect(device.calls.contains { if case .update(_, 0, 0, 1024, 1024, .r8) = $0 { true } else { false } })
        let allocations = device.calls.filter { if case .allocate = $0 { true } else { false } }
        #expect(allocations.count == 1)
    }

    @Test func overBudgetEvictsTheLeastRecentlyUsedAndDeletesItsTexture() throws {
        let device = FakeGLDevice()
        let cache = GLTextureCache(device: device, byteBudget: 4 * 4 * 4 * 2)
        let a = image(4, 4), b = image(4, 4), c = image(4, 4)
        _ = try cache.texture(for: a)
        _ = try cache.texture(for: b)
        _ = try cache.texture(for: c)
        #expect(cache.count == 2)
        #expect(device.calls.contains { if case .deleteTexture = $0 { true } else { false } })
        _ = try cache.texture(for: a)
        #expect(cache.uploadCount == 4)
    }

    @Test func samplingIsOnlySetWhenItChanges() throws {
        let device = FakeGLDevice()
        let cache = GLTextureCache(device: device)
        let t = try cache.texture(for: image()).texture
        t.setSampling(filter: .linear)
        t.setSampling(filter: .linear)
        t.setSampling(filter: .nearest, wrap: .repeat)
        #expect(device.calls.filter { if case .setSampling = $0 { true } else { false } }.count == 2)
    }
}

@MainActor
@Suite("GLTextureErrorRecovery")
struct GLTextureErrorRecoveryTests {

    @Test func staleErrorBeforeAnUploadDoesNotFailIt() throws {
        let device = FakeGLDevice()
        // takeError() #1 drains the stale error, #2 is the upload's own check.
        device.queuedErrors = [1280, 0]
        let texture = try GLTexture(device: device, width: 1, height: 1, format: .srgba8, bytes: [0, 0, 255, 255])
        #expect(texture.width == 1)
    }

    @Test func aFailedUploadThrowsAndDeletesTheTexture() {
        let device = FakeGLDevice()
        device.queuedErrors = [0, 1285] // GL_OUT_OF_MEMORY after the upload
        #expect(throws: RenderingError.textureTooLarge(width: 1, height: 1)) {
            _ = try GLTexture(device: device, width: 1, height: 1, format: .srgba8, bytes: [0, 0, 0, 0])
        }
        #expect(device.calls.contains { if case .deleteTexture = $0 { true } else { false } })
    }

    @Test func theCacheStaysUsableAfterAFailure() throws {
        let device = FakeGLDevice()
        let cache = GLTextureCache(device: device)
        device.queuedErrors = [0, 1285]
        let picture = GraphicsImage(width: 1, height: 1, pixels: [1, 2, 3, 255])
        #expect(throws: RenderingError.self) { _ = try cache.texture(for: picture) }
        #expect(cache.count == 0)
        _ = try cache.texture(for: picture)
        #expect(cache.count == 1)
    }
}

@MainActor
@Suite("GLGrayscaleImage")
struct GLGrayscaleImageTests {

    @Test func grayImageUploadsOneChannelAndTheShaderDecodesIt() {
        let gray = GraphicsImage(width: 2, height: 1, pixelFormat: .gray8, pixels: [255, 128])
        let prepared = GLTextureLoader.prepare(gray)
        #expect(prepared.format == .r8 && prepared.swizzle == .gray && prepared.bytes == [255, 128])
        #expect(prepared.isEncodedGray)
    }

    @Test(.enabled(if: GLTestContext.isEnabled))
    func grayImageIsGrayOnTheGPU() throws {
        let problems = try GLChecks.grayImage()
        #expect(problems.isEmpty, "\(problems)")
    }
}
