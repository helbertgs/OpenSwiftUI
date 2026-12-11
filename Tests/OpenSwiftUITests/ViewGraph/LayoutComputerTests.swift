//
// LayoutComputerTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor @Suite("LayoutComputer")
struct LayoutComputerTests {
    let ten = Size3D(width: 10, height: 10)

    @Test func `fixed ignores the proposal`() {
        let computer = LayoutComputer.fixed(Size3D(width: 30, height: 20))
        #expect(computer.sizeThatFits(.unspecified) == Size3D(width: 30, height: 20))
        #expect(computer.sizeThatFits(ProposedViewSize(width: 100, height: 100)) == Size3D(width: 30, height: 20))
        #expect(computer.sizeThatFits(.zero) == Size3D(width: 30, height: 20))
    }

    @Test func `flexible with A nil proposal uses the ideal size`() {
        let computer = LayoutComputer.flexible(ideal: ten)
        #expect(computer.sizeThatFits(.unspecified) == ten)
        // Only the nil dimension falls back to the ideal one.
        #expect(computer.sizeThatFits(ProposedViewSize(width: 40, height: nil)) == Size3D(width: 40, height: 10))
        #expect(computer.sizeThatFits(ProposedViewSize(width: nil, height: 7)) == Size3D(width: 10, height: 7))
    }

    @Test func `flexible takes the proposal`() {
        let computer = LayoutComputer.flexible(ideal: ten)
        #expect(computer.sizeThatFits(ProposedViewSize(width: 40, height: 25)) == Size3D(width: 40, height: 25))
        #expect(computer.sizeThatFits(.zero) == Size3D(width: 0, height: 0))
        // An infinite proposal is answered with infinity: containers use it to measure flexibility.
        #expect(computer.sizeThatFits(.infinity) == Size3D(width: .infinity, height: .infinity))
        #expect(computer.sizeThatFits(ProposedViewSize(width: -5, height: 3)) == Size3D(width: 0, height: 3))
    }

    @Test func `a closure computes the size`() {
        let computer = LayoutComputer { proposal in
            Size3D(width: (proposal.width ?? 0) * 2, height: 1)
        }
        #expect(computer.sizeThatFits(ProposedViewSize(width: 8, height: 8)) == Size3D(width: 16, height: 1))
        #expect(computer.sizeThatFits(.unspecified) == Size3D(width: 0, height: 1))
    }

    @Test func `the default computer is zero`() {
        #expect(LayoutComputer().sizeThatFits(.infinity) == .zero)
    }

    @Test func `unspecified dimensions are replaced`() {
        #expect(ProposedViewSize(width: 4, height: nil).replacingUnspecifiedDimensions() == Size3D(width: 4, height: 10))
        #expect(ProposedViewSize.unspecified.replacingUnspecifiedDimensions(by: Size3D(width: 1, height: 2)) == Size3D(width: 1, height: 2))
    }
}
