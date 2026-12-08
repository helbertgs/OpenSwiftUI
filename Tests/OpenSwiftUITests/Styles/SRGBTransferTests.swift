//
// SRGBTransferTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
@testable import OpenSwiftUI

@Suite("SRGBTransfer")
struct SRGBTransferTests {
    @Test func decodesMidGray() {
        #expect(abs(SRGBTransfer.decode(0.5) - 0.214041) < 1e-6)
    }

    @Test func endpointsAreExact() {
        #expect(SRGBTransfer.decode(0) == 0)
        #expect(SRGBTransfer.decode(1) == 1)
        #expect(SRGBTransfer.encode(0) == 0)
        #expect(abs(SRGBTransfer.encode(1) - 1) < 1e-12)
    }

    @Test func roundTripsAcrossTheRange() {
        for i in 0..<256 {
            let x = Double(i) / 255
            #expect(abs(SRGBTransfer.encode(SRGBTransfer.decode(x)) - x) < 1e-9)
        }
    }

    @Test func mirrorsNegativeInputs() {
        #expect(SRGBTransfer.decode(-0.5) == -SRGBTransfer.decode(0.5))
        #expect(SRGBTransfer.encode(-0.2) == -SRGBTransfer.encode(0.2))
    }
}
