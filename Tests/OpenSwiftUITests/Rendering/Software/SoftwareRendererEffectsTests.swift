//
// SoftwareRendererEffectsTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
import Testing
@testable import OpenSwiftUI

@Suite("SoftwareRendererEffects")
struct SoftwareRendererEffectsTests {
    typealias S = SoftwareTestSupport

    static let everything = Path(Rect3D(x: 0, y: 0, width: 20, height: 20))

    // MARK: US-060

    @Test func threeNestedClipsLeaveTheirIntersection() throws {
        let surface = try S.render(width: 20, height: 20) {
            $0.clip(to: Path(Rect3D(x: 0, y: 0, width: 12, height: 12)))
            $0.clip(to: Path(Rect3D(x: 4, y: 2, width: 12, height: 12)))
            $0.clip(to: Path(Rect3D(x: 2, y: 4, width: 8, height: 8)))
            $0.fill(Self.everything, with: .color(.red))
        }
        // x in 4..<10, y in 4..<12
        #expect(S.count(surface) { $0 == S.red } == 6 * 8)
        #expect(surface.pixel(x: 4, y: 4) == S.red && surface.pixel(x: 9, y: 11) == S.red)
        #expect(surface.pixel(x: 3, y: 4) == S.clear && surface.pixel(x: 10, y: 4) == S.clear && surface.pixel(x: 4, y: 12) == S.clear)
    }

    @Test func inverseCircleClipLeavesAHole() throws {
        let surface = try S.render(width: 20, height: 20) {
            $0.clip(to: Path(ellipseIn: Rect3D(x: 5, y: 5, width: 10, height: 10)), options: .inverse)
            $0.fill(Self.everything, with: .color(.red))
        }
        #expect(surface.pixel(x: 10, y: 10) == S.clear)
        #expect(surface.pixel(x: 1, y: 1) == S.red)
        #expect(surface.pixel(x: 18, y: 18) == S.red)
    }

    @Test func clipDoesNotAffectSiblingsDrawnFromAnEarlierCopy() throws {
        let surface = try S.render(width: 20, height: 20) { context in
            var clipped = context
            clipped.clip(to: Path(Rect3D(x: 0, y: 0, width: 5, height: 5)))
            clipped.fill(Self.everything, with: .color(.red))
            context.fill(Path(Rect3D(x: 10, y: 10, width: 5, height: 5)), with: .color(.blue))
        }
        #expect(S.count(surface) { $0 == S.red } == 25)
        #expect(surface.pixel(x: 12, y: 12)!.alpha == 255)
        #expect(surface.pixel(x: 12, y: 12) != S.red)
    }

    @Test func clipEdgesAreAntiAliased() throws {
        let surface = try S.render(width: 20, height: 20) {
            $0.clip(to: Path(Rect3D(x: 0, y: 0, width: 10.5, height: 20)))
            $0.fill(Self.everything, with: .color(.red))
        }
        let edge = surface.pixel(x: 10, y: 5)!
        #expect(edge.alpha > 100 && edge.alpha < 160)
        #expect(surface.pixel(x: 11, y: 5) == S.clear)
    }

    @Test func clipsFollowTheTransformAtTheTimeTheyWerePushed() throws {
        let surface = try S.render(width: 20, height: 20) {
            $0.translateBy(x: 10, y: 0)
            $0.clip(to: Path(Rect3D(x: 0, y: 0, width: 5, height: 5)))
            $0.fill(Path(Rect3D(x: -10, y: 0, width: 40, height: 20)), with: .color(.red))
        }
        #expect(surface.pixel(x: 12, y: 2) == S.red)
        #expect(surface.pixel(x: 2, y: 2) == S.clear)
    }

    @Test func emptyAndSingularClipsDrawNothing() throws {
        let empty = try S.render(width: 8, height: 8) {
            $0.clip(to: Path())
            $0.fill(Path(Rect3D(x: 0, y: 0, width: 8, height: 8)), with: .color(.red))
        }
        #expect(S.count(empty) { $0.alpha > 0 } == 0)
        let rotated = try S.render(width: 20, height: 20) {
            $0.rotate(by: Angle2D(degrees: 45))
            $0.clip(to: Path(Rect3D(x: 4, y: -5, width: 10, height: 10)))
            $0.fill(Path(Rect3D(x: -40, y: -40, width: 80, height: 80)), with: .color(.red))
        }
        #expect(S.count(rotated) { $0.alpha == 255 } > 20)
        #expect(S.count(rotated) { $0.alpha > 0 && $0.alpha < 255 } > 4) // the rotated clip has soft edges
    }

    // MARK: US-061

    @Test func opacityOnASingleItemMultipliesItsAlpha() throws {
        let surface = try S.render(width: 4, height: 4) {
            $0.opacity = 0.5
            $0.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 4)), with: .color(.white))
        }
        let p = surface.pixel(x: 1, y: 1)!
        #expect(p.alpha == 128)
    }

    @Test func overlappingChildrenUnderOneOpacityShowNoDarkerOverlap() throws {
        let list = DisplayList(items: [S.effect(.opacity(0.5), [S.rect(0, 0, 6, 6), S.rect(3, 3, 6, 6)])])
        let surface = try S.render(list, width: 10, height: 10)
        let single = surface.pixel(x: 1, y: 1)!
        let overlap = surface.pixel(x: 4, y: 4)!
        #expect(single == surface.pixel(x: 7, y: 7))
        #expect(overlap == single) // same color and alpha: they do not stack
        #expect(single.alpha == 128)
    }

    @Test func separateOpacityDrawsDoStack() throws {
        let surface = try S.render(width: 10, height: 10) {
            $0.opacity = 0.5
            $0.fill(Path(Rect3D(x: 0, y: 0, width: 6, height: 6)), with: .color(.red))
            $0.fill(Path(Rect3D(x: 3, y: 3, width: 6, height: 6)), with: .color(.red))
        }
        #expect(surface.pixel(x: 4, y: 4)!.alpha > surface.pixel(x: 1, y: 1)!.alpha)
    }

    @Test func multiplyOfRedOverBlueIsBlack() throws {
        let surface = try S.render(width: 4, height: 4) {
            $0.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 4)), with: .color(Color(.sRGB, red: 0, green: 0, blue: 1)))
            $0.blendMode = .multiply
            $0.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 4)), with: .color(Color(.sRGB, red: 1, green: 0, blue: 0)))
        }
        #expect(surface.pixel(x: 1, y: 1) == .init(red: 0, green: 0, blue: 0, alpha: 255))
    }

    @Test func blendEffectAppliesToItsChildren() throws {
        let list = DisplayList(items: [
            S.rect(0, 0, 4, 4, Color(.sRGB, red: 0, green: 0, blue: 1)),
            S.effect(.blendMode(.screen), [S.rect(0, 0, 4, 4, Color(.sRGB, red: 1, green: 0, blue: 0))]),
        ])
        let surface = try S.render(list, width: 4, height: 4)
        #expect(surface.pixel(x: 1, y: 1) == .init(red: 255, green: 0, blue: 255, alpha: 255))
    }

    // MARK: US-062

    @Test func compositingGroupFlattensBeforeOpacity() throws {
        let list = DisplayList(items: [S.effect(.opacity(0.5), [S.rect(0, 0, 4, 4), S.rect(2, 2, 4, 4, .blue), S.rect(4, 4, 4, 4, .green)])])
        let surface = try S.render(list, width: 8, height: 8)
        #expect(surface.pixel(x: 0, y: 0)!.alpha == 128)
        #expect(surface.pixel(x: 3, y: 3)!.alpha == 128) // blue over red, then halved
        #expect(surface.pixel(x: 3, y: 3) != surface.pixel(x: 0, y: 0))
        #expect(surface.pixel(x: 7, y: 7)!.alpha == 128)
    }

    @Test func explicitCompositingGroupRendersItsChildren() throws {
        let list = DisplayList(items: [S.effect(.compositingGroup, [S.rect(0, 0, 4, 4), S.rect(2, 2, 4, 4, .blue)])])
        let surface = try S.render(list, width: 8, height: 8)
        #expect(surface.pixel(x: 0, y: 0) == S.red)
        #expect(surface.pixel(x: 3, y: 3) != S.red && surface.pixel(x: 3, y: 3)!.alpha == 255)
    }

    @Test func groupsAreLimitedByTheClip() throws {
        let list = DisplayList(items: [S.effect(.clip(Path(Rect3D(x: 0, y: 0, width: 3, height: 8)), FillStyle(), []), [
            S.effect(.compositingGroup, [S.rect(0, 0, 8, 8)])
        ])])
        let surface = try S.render(list, width: 8, height: 8)
        #expect(S.count(surface) { $0 == S.red } == 24)
    }

    @Test func tooLargeGroupsThrow() {
        let list = DisplayList(items: [S.effect(.compositingGroup, [S.rect(0, 0, 20_000, 1), S.rect(0, 0, 10, 1)])])
        #expect(throws: RenderingError.surfaceTooLarge(width: 20_000, height: 1)) {
            try SoftwareTestSupport.render(list, width: 20_000, height: 1)
        }
    }

    @Test func emptyGroupsAndOffscreenGroupsDoNothing() throws {
        let list = DisplayList(items: [
            S.effect(.compositingGroup, []),
            S.effect(.compositingGroup, [S.rect(100, 100, 5, 5), S.rect(120, 120, 5, 5)]),
        ])
        let surface = try S.render(list, width: 8, height: 8)
        #expect(S.count(surface) { $0.alpha > 0 } == 0)
    }

    // MARK: US-063

    @Test func squareMaskedByCircleEqualsCircleClippedSquare() throws {
        let circle = Path(ellipseIn: Rect3D(x: 4, y: 4, width: 14, height: 14))
        let square = Path(Rect3D(x: 2, y: 2, width: 18, height: 18))
        let masked = try S.render(width: 22, height: 22) { context in
            context.clipToLayer { $0.fill(circle, with: .color(.white)) }
            context.fill(square, with: .color(.red))
        }
        let clipped = try S.render(width: 22, height: 22) { context in
            context.clip(to: circle)
            context.fill(square, with: .color(.red))
        }
        for y in 0..<22 { for x in 0..<22 {
            let a = masked.pixel(x: x, y: y)!, b = clipped.pixel(x: x, y: y)!
            #expect(abs(Int(a.alpha) - Int(b.alpha)) <= 1, "pixel \(x),\(y)")
            #expect(abs(Int(a.red) - Int(b.red)) <= 1)
        } }
        #expect(S.count(masked) { $0.alpha == 255 } > 100)
    }

    @Test func inverseMaskKeepsTheOutside() throws {
        let circle = Path(ellipseIn: Rect3D(x: 4, y: 4, width: 14, height: 14))
        let surface = try S.render(width: 22, height: 22) { context in
            context.clipToLayer(options: .inverse) { $0.fill(circle, with: .color(.white)) }
            context.fill(Path(Rect3D(x: 0, y: 0, width: 22, height: 22)), with: .color(.red))
        }
        #expect(surface.pixel(x: 11, y: 11) == S.clear)
        #expect(surface.pixel(x: 1, y: 1) == S.red)
    }

    @Test func maskOpacityScalesCoverage() throws {
        let surface = try S.render(width: 8, height: 8) { context in
            context.clipToLayer(opacity: 0.5) { $0.fill(Path(Rect3D(x: 0, y: 0, width: 8, height: 8)), with: .color(.white)) }
            context.fill(Path(Rect3D(x: 0, y: 0, width: 8, height: 8)), with: .color(.red))
        }
        #expect(abs(Int(surface.pixel(x: 4, y: 4)!.alpha) - 128) <= 1)
    }
}
