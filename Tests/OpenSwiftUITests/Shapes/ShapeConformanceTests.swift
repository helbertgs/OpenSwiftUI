//
// ShapeConformanceTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("ShapeConformance")
struct ShapeConformanceTests {
    func use(_: some View) {}

    @Test func `shapes are views`() {
        use(Rectangle())
        use(Circle())
        use(RoundedRectangle(cornerRadius: 4))
        use(AnyShape(Circle()))
        use(Rectangle().stroke(style: StrokeStyle()))
        use(Rectangle().offset(x: 1, y: 2))
        #expect(Rectangle.role == .fill)
    }

    @Test func `animatable data defaults to empty`() {
        var rectangle = Rectangle()
        rectangle.animatableData = EmptyAnimatableData()
        #expect(rectangle.animatableData == EmptyAnimatableData())
    }

    @Test func `colors are shape styles`() {
        use(Rectangle().fill(.red))
        use(Circle().fill(Color.blue.opacity(0.5)))
        use(Rectangle().fill(Color.Resolved(red: 1, green: 0, blue: 0)))
        use(Rectangle().fill(AnyShapeStyle(Color.green)))
        use(Capsule().fill(.linearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom)))
    }

    @Test func `fill overloads are unambiguous`() {
        let plain = Rectangle().fill()
        let foreground = Rectangle().fill(.foreground)
        let evenOdd = Rectangle().fill(.foreground, style: FillStyle(eoFill: true))
        #expect(!plain.fillStyle.isEOFilled)
        #expect(!foreground.fillStyle.isEOFilled)
        #expect(evenOdd.fillStyle.isEOFilled)
    }
}
