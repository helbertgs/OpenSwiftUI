//
// SRGBTransferTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@Suite("SRGBTransfer")
struct SRGBTransferTests {
    @Test func `decodes mid gray`() {
        #expect(abs(SRGBTransfer.decode(0.5) - 0.214041) < 1e-6)
    }

    @Test func `endpoints are exact`() {
        #expect(SRGBTransfer.decode(0) == 0)
        #expect(SRGBTransfer.decode(1) == 1)
        #expect(SRGBTransfer.encode(0) == 0)
        #expect(abs(SRGBTransfer.encode(1) - 1) < 1e-12)
    }

    @Test func `round trips across the range`() {
        for i in 0 ..< 256 {
            let x = Double(i) / 255
            #expect(abs(SRGBTransfer.encode(SRGBTransfer.decode(x)) - x) < 1e-9)
        }
    }

    @Test func `mirrors negative inputs`() {
        #expect(SRGBTransfer.decode(-0.5) == -SRGBTransfer.decode(0.5))
        #expect(SRGBTransfer.encode(-0.2) == -SRGBTransfer.encode(0.2))
    }
}
