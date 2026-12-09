//
// FrameModifierTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

@MainActor @Suite("FrameModifier")
struct FrameModifierTests {

    // MARK: - Fixed frame

    @Test func aFixedFrameHasTheFixedSize() {
        let view = Color.red.frame(width: 30, height: 20)
        #expect(measure(view, ProposedViewSize(width: 100, height: 100)) == Size3D(width: 30, height: 20))
        #expect(measure(view, .unspecified) == Size3D(width: 30, height: 20))
    }

    @Test func aFixedFrameGivesItsContentTheFixedSize() {
        let list = displayList(of: Color.red.frame(width: 30, height: 20), size: Size3D(width: 100, height: 100))
        #expect(list.colorFrames == [[35, 40, 30, 20]])
    }

    @Test func aNilDimensionPassesTheProposalThrough() {
        let width = Color.red.frame(width: 30)
        #expect(measure(width, ProposedViewSize(width: 100, height: 50)) == Size3D(width: 30, height: 50))
        let height = Color.red.frame(height: 30)
        #expect(measure(height, ProposedViewSize(width: 100, height: 50)) == Size3D(width: 100, height: 30))
    }

    @Test func aFixedFrameAlignsItsContent() {
        // A 10 x 10 box inside a 40 x 40 frame.
        let top = displayList(of: FixedBox(10, 10).frame(width: 40, height: 40, alignment: .topLeading), size: Size3D(width: 40, height: 40))
        #expect(top.colorFrames == [[0, 0, 10, 10]])
        let bottom = displayList(of: FixedBox(10, 10).frame(width: 40, height: 40, alignment: .bottomTrailing), size: Size3D(width: 40, height: 40))
        #expect(bottom.colorFrames == [[30, 30, 10, 10]])
        let center = displayList(of: FixedBox(10, 10).frame(width: 40, height: 40), size: Size3D(width: 40, height: 40))
        #expect(center.colorFrames == [[15, 15, 10, 10]])
    }

    @Test func aFixedFrameKeepsTheSizeOfAContentThatIsBiggerThanIt() {
        let view = FixedBox(50, 50).frame(width: 10, height: 10)
        #expect(measure(view, .unspecified) == Size3D(width: 10, height: 10))
        let list = displayList(of: view, size: Size3D(width: 10, height: 10))
        #expect(list.colorFrames == [[-20, -20, 50, 50]])
    }

    @Test func framesNest() {
        let view = Color.red.frame(width: 10, height: 10).frame(width: 30, height: 30)
        #expect(measure(view, .unspecified) == Size3D(width: 30, height: 30))
        #expect(displayList(of: view, size: Size3D(width: 30, height: 30)).colorFrames == [[10, 10, 10, 10]])
    }

    // MARK: - Flexible frame

    @Test func aMaxWidthOfInfinityTakesTheProposal() {
        let view = FixedBox(10, 10).frame(maxWidth: .infinity)
        #expect(measure(view, ProposedViewSize(width: 80, height: 40)) == Size3D(width: 80, height: 10))
        let list = displayList(of: view, size: Size3D(width: 80, height: 40))
        // The frame is 80 wide and 10 high, centered; the box is centered in the frame.
        #expect(list.colorFrames == [[35, 15, 10, 10]])
    }

    @Test func aMaxWidthAndHeightOfInfinityFillTheProposal() {
        let view = Color.red.frame(maxWidth: .infinity, maxHeight: .infinity)
        #expect(measure(view, ProposedViewSize(width: 80, height: 40)) == Size3D(width: 80, height: 40))
        #expect(displayList(of: view, size: Size3D(width: 80, height: 40)).colorFrames == [[0, 0, 80, 40]])
    }

    @Test func aMaxWidthClampsTheProposal() {
        let view = Color.red.frame(maxWidth: 50)
        #expect(measure(view, ProposedViewSize(width: 80, height: 40)) == Size3D(width: 50, height: 40))
        #expect(measure(view, ProposedViewSize(width: 20, height: 40)) == Size3D(width: 20, height: 40))
    }

    @Test func aMinWidthRaisesTheSize() {
        let view = FixedBox(10, 10).frame(minWidth: 30, minHeight: 20)
        #expect(measure(view, ProposedViewSize(width: 5, height: 5)) == Size3D(width: 30, height: 20))
        #expect(measure(view, .unspecified) == Size3D(width: 30, height: 20))
        // A fixed box ignores the proposal, so the frame is as big as the box when that is more than the minimum.
        #expect(measure(FixedBox(50, 50).frame(minWidth: 30, minHeight: 20), .unspecified) == Size3D(width: 50, height: 50))
    }

    @Test func aMinAndMaxClampTheSizeOfTheContent() {
        let view = FixedBox(100, 5).frame(minWidth: 10, maxWidth: 40, minHeight: 10, maxHeight: 40)
        #expect(measure(view, .unspecified) == Size3D(width: 40, height: 10))
    }

    @Test func theIdealSizeAnswersAnUnspecifiedProposal() {
        let view = Color.red.frame(idealWidth: 60, idealHeight: 30)
        #expect(measure(view, .unspecified) == Size3D(width: 60, height: 30))
        #expect(measure(view, ProposedViewSize(width: 20, height: 20)) == Size3D(width: 20, height: 20))
    }

    @Test func aFlexibleFrameAlignsItsContent() {
        let view = FixedBox(10, 10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        #expect(displayList(of: view, size: Size3D(width: 80, height: 40)).colorFrames == [[0, 0, 10, 10]])
        let trailing = FixedBox(10, 10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        #expect(displayList(of: trailing, size: Size3D(width: 80, height: 40)).colorFrames == [[70, 30, 10, 10]])
    }

    @Test func aFlexibleFrameInsideAStackTakesTheRemainder() {
        let list = displayList(of: HStack(spacing: 0) {
            FixedBox(20, 10)
            FixedBox(10, 10, color: .blue).frame(maxWidth: .infinity)
        }, size: Size3D(width: 100, height: 10))
        #expect(list.colorFrames == [[0, 0, 20, 10], [55, 0, 10, 10]])
    }

    // MARK: - Updates

    @Test func aFrameFollowsItsValue() {
        struct Box : View {
            var width: Double
            var body: some View { Color.red.frame(width: width, height: 10) }
        }
        let graph = ViewGraph(rootView: Box(width: 10), size: Size3D(width: 100, height: 10))
        #expect(graph.displayList().0.colorFrames == [[45, 0, 10, 10]])
        let attributes = graph.graph.arena.count
        graph.setRootView(Box(width: 20))
        #expect(graph.displayList().0.colorFrames == [[40, 0, 20, 10]])
        #expect(graph.graph.arena.count == attributes)
    }
}
