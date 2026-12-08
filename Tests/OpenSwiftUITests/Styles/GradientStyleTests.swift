//
// GradientStyleTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

@MainActor
@Suite("GradientStyle")
struct GradientStyleTests {
    static let env = EnvironmentValues()
    static let bounds = Rect3D(x: 0, y: 0, width: 100, height: 50)

    static func shading<S: ShapeStyle>(_ style: S, in rect: Rect3D = bounds) -> GraphicsContext.ResolvedShading {
        style._resolveShading(in: rect, environment: env)
    }

    @Test func linearGradientMapsUnitPointsIntoTheBounds() {
        let style = LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing)
        guard case .gradient(let gradient, let geometry, let options) = Self.shading(style) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(geometry == .axial(Point3D(x: 0, y: 25), Point3D(x: 100, y: 25)))
        #expect(options == [])
        #expect(gradient.stops.count == 2)
        #expect(gradient.stops[0].color == Color.red.resolve(in: Self.env))
    }

    @Test func linearGradientHonorsTheBoundsOrigin() {
        let style = LinearGradient(colors: [.red, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        guard case .gradient(_, let geometry, _) = Self.shading(style, in: Rect3D(x: 10, y: 20, width: 100, height: 50)) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(geometry == .axial(Point3D(x: 10, y: 20), Point3D(x: 110, y: 70)))
    }

    @Test func linearGradientInitializersAgree() {
        let a = LinearGradient(gradient: Gradient(colors: [.red, .blue]), startPoint: .top, endPoint: .bottom)
        let b = LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom)
        let c = LinearGradient(stops: [Gradient.Stop(color: .red, location: 0), Gradient.Stop(color: .blue, location: 1)], startPoint: .top, endPoint: .bottom)
        #expect(Self.shading(a) == Self.shading(b))
        #expect(Self.shading(a) == Self.shading(c))
        #expect(Self.shading(.linearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom)) == Self.shading(a))
        #expect(Self.shading(.linearGradient(Gradient(colors: [.red, .blue]), startPoint: .top, endPoint: .bottom)) == Self.shading(a))
        #expect(Self.shading(.linearGradient(stops: c.gradient.stops, startPoint: .top, endPoint: .bottom)) == Self.shading(a))
    }

    @Test func radialGradient() {
        let style = RadialGradient(colors: [.white, .black], center: .center, startRadius: 5, endRadius: 40)
        guard case .gradient(_, let geometry, _) = Self.shading(style) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(geometry == .radial(Point3D(x: 50, y: 25), 5, 40))
        #expect(Self.shading(.radialGradient(colors: [.white, .black], center: .center, startRadius: 5, endRadius: 40)) == Self.shading(style))
    }

    @Test func angularGradientWithAngles() {
        let style = AngularGradient(colors: [.red, .blue], center: .center, startAngle: Angle2D(degrees: 10), endAngle: Angle2D(degrees: 200))
        guard case .gradient(_, let geometry, _) = Self.shading(style) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(geometry == .angular(Point3D(x: 50, y: 25), Angle2D(degrees: 10), Angle2D(degrees: 200)))
        #expect(Self.shading(.angularGradient(colors: [.red, .blue], center: .center, startAngle: Angle2D(degrees: 10), endAngle: Angle2D(degrees: 200))) == Self.shading(style))
    }

    @Test func conicGradientWithAnAngle() {
        let style = AngularGradient(gradient: Gradient(colors: [.red, .blue]), center: .topLeading, angle: Angle2D(degrees: 90))
        guard case .gradient(_, let geometry, _) = Self.shading(style) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(geometry == .conic(Point3D(x: 0, y: 0), Angle2D(degrees: 90).radians))
        #expect(Self.shading(.conicGradient(colors: [.red, .blue], center: .topLeading, angle: Angle2D(degrees: 90))) == Self.shading(style))
    }

    @Test func ellipticalGradient() {
        let style = EllipticalGradient(colors: [.red, .blue])
        guard case .gradient(_, let geometry, _) = Self.shading(style) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(geometry == .elliptical(Self.bounds, 0, 0.5))
        let custom = EllipticalGradient(gradient: Gradient(colors: [.red, .blue]), center: .top, startRadiusFraction: 0.1, endRadiusFraction: 0.9)
        guard case .gradient(_, let g2, _) = Self.shading(custom) else {
            Issue.record("expected a gradient")
            return
        }
        #expect(g2 == .elliptical(Self.bounds, 0.1, 0.9))
        #expect(Self.shading(.ellipticalGradient(colors: [.red, .blue])) == Self.shading(style))
    }

    @Test func gradientsAreViews() {
        func use(_ view: some View) {}
        use(LinearGradient(colors: [.red], startPoint: .top, endPoint: .bottom))
        use(RadialGradient(colors: [.red], center: .center, startRadius: 0, endRadius: 1))
        use(AngularGradient(colors: [.red], center: .center, angle: .zero))
        use(EllipticalGradient(colors: [.red]))
    }
}
