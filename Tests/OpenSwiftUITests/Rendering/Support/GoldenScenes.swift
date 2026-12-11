//
// GoldenScenes.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
@testable import OpenSwiftUI

/// A scene that more than one backend renders: the software goldens, and the GL-vs-software comparison.
///
/// This file does not import Testing, so a temporary executable can render the same scenes where `swift test` cannot run GL.
@MainActor
struct GoldenScene {
    let name: String
    /// Scenes with anti-aliased curves are compared with a looser tolerance (2/255 instead of 1/255).
    let curvedEdges: Bool
    /// Whether a stored golden exists (`SoftwareGoldenTests`). Extra scenes are only compared between backends.
    let isGolden: Bool
    let make: @MainActor () -> DisplayList

    var list: DisplayList { make() }
}

@MainActor
enum GoldenScenes {
    static let side = 128.0
    static let size = Size3D(width: side, height: side)

    static func record(_ body: (inout GraphicsContext) -> Void) -> DisplayList {
        GraphicsContext.record(size: size, body)
    }

    static func background(_ context: inout GraphicsContext) {
        context.fill(Path(Rect3D(x: 0, y: 0, width: side, height: side)), with: .color(Color(.sRGB, white: 0.95)))
    }

    static func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: Color = .red) -> DisplayList.Item {
        let r = Rect3D(x: x, y: y, width: w, height: h)
        return DisplayList.Item(frame: r, value: .content(.init(.shape(Path(r), .color(color.resolve(in: EnvironmentValues())), .fill(FillStyle())))))
    }

    static func effect(_ e: DisplayList.Effect, _ items: [DisplayList.Item]) -> DisplayList.Item {
        DisplayList.Item(frame: Rect3D(x: 0, y: 0, width: 1, height: 1), value: .effect(e, DisplayList(items: items)))
    }

    // MARK: Fixtures

    /// `tiny-test.ttf`, whose glyphs are plain boxes, registered under a name of its own.
    static let tinyFont: String = {
        let url = URL(fileURLWithPath: #filePath).resolvingSymlinksInPath()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Fonts/tiny-test.ttf")
        if let face = FontFace(contentsOf: url) { FontLibrary.shared.register(face, as: "GoldenTiny") }
        return "GoldenTiny"
    }()

    static func text(_ string: String, size: Double = 12) -> Text {
        Text(verbatim: string).font(.custom(tinyFont, size: size))
    }

    /// An 8×8 bitmap with colors, an opaque border and a translucent middle. Stored as software stores it.
    static func testImage() -> GraphicsImage {
        var bytes: [UInt8] = []
        for y in 0 ..< 8 {
            for x in 0 ..< 8 {
                let edge = x == 0 || y == 0 || x == 7 || y == 7
                let alpha = edge ? 1.0 : (x + y).isMultiple(of: 2) ? 0.5 : 0.25
                let base: SIMD3<Double> = [SIMD3(1, 0.2, 0.1), SIMD3(0.1, 0.8, 0.2), SIMD3(0.1, 0.3, 1), SIMD3(1, 0.9, 0.1)][(x / 4) + 2 * (y / 4)]
                let linear = SIMD3(SRGBTransfer.decode(base.x), SRGBTransfer.decode(base.y), SRGBTransfer.decode(base.z)) * alpha
                let pixel = Software.Composition.store(SIMD4(linear.x, linear.y, linear.z, alpha), format: .rgba8Premultiplied)
                bytes += [pixel.red, pixel.green, pixel.blue, pixel.alpha]
            }
        }
        return GraphicsImage(width: 8, height: 8, pixels: bytes)
    }

    static func grayImage() -> GraphicsImage {
        GraphicsImage(width: 4, height: 1, pixelFormat: .gray8, pixels: [255, 180, 90, 20])
    }

    // MARK: Scenes

    static let all: [GoldenScene] = [
        GoldenScene(name: "shapes", curvedEdges: true, isGolden: true, make: shapes),
        GoldenScene(name: "gradients", curvedEdges: false, isGolden: true, make: gradients),
        GoldenScene(name: "clips", curvedEdges: true, isGolden: true, make: clips),
        GoldenScene(name: "groups-opacity", curvedEdges: false, isGolden: true, make: groupsOpacity),
        GoldenScene(name: "groups-mask", curvedEdges: true, isGolden: true, make: groupsMask),
        GoldenScene(name: "blend", curvedEdges: true, isGolden: true, make: blend),
        GoldenScene(name: "effects", curvedEdges: false, isGolden: true, make: effects),
        GoldenScene(name: "text", curvedEdges: true, isGolden: true, make: textScene),
    ]

    /// Scenes only the backend comparison renders.
    static let extras: [GoldenScene] = [
        GoldenScene(name: "nested-clips", curvedEdges: true, isGolden: false, make: nestedClips),
        GoldenScene(name: "images", curvedEdges: false, isGolden: false, make: images),
        GoldenScene(name: "image-paint", curvedEdges: false, isGolden: false, make: imagePaint),
        GoldenScene(name: "blend-image-text", curvedEdges: true, isGolden: false, make: blendImageText),
        GoldenScene(name: "fill-shapes", curvedEdges: true, isGolden: false, make: fillShapes),
        GoldenScene(name: "strokes", curvedEdges: true, isGolden: false, make: strokes),
        GoldenScene(name: "gradients-more", curvedEdges: false, isGolden: false, make: gradientsMore),
        GoldenScene(name: "partial-alpha", curvedEdges: true, isGolden: false, make: partialAlpha),
    ]

    static func scene(_ name: String) -> GoldenScene {
        (all + extras).first { $0.name == name }!
    }

    static func shapes() -> DisplayList {
        record { c in
            background(&c)
            c.fill(Path(Rect3D(x: 4, y: 4, width: 28, height: 20)), with: .color(.red))
            c.fill(Path(roundedRect: Rect3D(x: 38, y: 4, width: 28, height: 20), cornerRadius: 8), with: .color(.orange))
            c.fill(Path(ellipseIn: Rect3D(x: 72, y: 4, width: 20, height: 20)), with: .color(.green))
            c.fill(Path(ellipseIn: Rect3D(x: 96, y: 4, width: 28, height: 20)), with: .color(.blue))
            c.fill(Path(roundedRect: Rect3D(x: 4, y: 30, width: 40, height: 16), cornerRadius: 8), with: .color(.purple))
            var line = Path()
            line.move(to: Point3D(x: 0, y: 0)); line.addLine(to: Point3D(x: 20, y: 0)); line.addLine(to: Point3D(x: 20, y: 14))
            let caps: [(LineCap, LineJoin)] = [(.butt, .miter), (.round, .round), (.square, .bevel)]
            for (i, (cap, join)) in caps.enumerated() {
                var context = c
                context.translateBy(x: 8 + Double(i) * 40, y: 60)
                context.stroke(line, with: .color(.black), style: StrokeStyle(lineWidth: 8, lineCap: cap, lineJoin: join))
            }
            c.stroke(Path(ellipseIn: Rect3D(x: 8, y: 90, width: 50, height: 30)), with: .color(.red), style: StrokeStyle(lineWidth: 3, dash: [6, 3]))
        }
    }

    static func gradients() -> DisplayList {
        let g = Gradient(colors: [.red, .yellow, .blue])
        return record { c in
            let cells: [(Double, Double, GraphicsContext.Shading)] = [
                (0, 0, .linearGradient(g, startPoint: Point3D(x: 8, y: 0), endPoint: Point3D(x: 56, y: 0))),
                (64, 0, .linearGradient(g, startPoint: Point3D(x: 72, y: 0), endPoint: Point3D(x: 96, y: 0), options: .mirror)),
                (0, 64, .radialGradient(g, center: Point3D(x: 32, y: 96), startRadius: 4, endRadius: 28)),
                (64, 64, .conicGradient(g, center: Point3D(x: 96, y: 96), angle: Angle2D(degrees: 30))),
                (0, 32, .radialGradient(g, center: Point3D(x: 16, y: 48), startRadius: 0, endRadius: 8, options: .mirror)),
                (64, 32, GraphicsContext.Shading(storage: .gradient(g, .elliptical(Rect3D(x: 64, y: 32, width: 64, height: 32), 0, 0.5), []))),
            ]
            for (x, y, shading) in cells {
                c.fill(Path(Rect3D(x: x + 2, y: y + 2, width: 60, height: y == 0 || y == 64 ? 60 : 28)), with: shading)
            }
        }
    }

    static func clips() -> DisplayList {
        record { c in
            background(&c)
            var nested = c
            nested.clip(to: Path(ellipseIn: Rect3D(x: 4, y: 4, width: 56, height: 56)))
            nested.clip(to: Path(Rect3D(x: 20, y: 0, width: 60, height: 40)))
            nested.fill(Path(Rect3D(x: 0, y: 0, width: 64, height: 64)), with: .color(.red))
            var inverse = c
            inverse.clip(to: Path(ellipseIn: Rect3D(x: 84, y: 20, width: 24, height: 24)), options: .inverse)
            inverse.fill(Path(Rect3D(x: 68, y: 4, width: 56, height: 56)), with: .color(.blue))
            var rotated = c
            rotated.translateBy(x: 32, y: 96)
            rotated.rotate(by: Angle2D(degrees: 30))
            rotated.clip(to: Path(Rect3D(x: -20, y: -12, width: 40, height: 24)))
            rotated.fill(Path(Rect3D(x: -40, y: -40, width: 80, height: 80)), with: .color(.green))
        }
    }

    /// Four nested clips, each a circle that is not a pixel rectangle: more than the two stencil bits, so the stack is replayed.
    static func nestedClips() -> DisplayList {
        record { c in
            background(&c)
            var a = c
            a.clip(to: Path(ellipseIn: Rect3D(x: 4, y: 4, width: 120, height: 120)))
            var b = a
            b.clip(to: Path(ellipseIn: Rect3D(x: 14, y: 8, width: 110, height: 112)))
            var d = b
            d.clip(to: Path(ellipseIn: Rect3D(x: 10, y: 14, width: 100, height: 100)))
            var e = d
            e.clip(to: Path(ellipseIn: Rect3D(x: 24, y: 20, width: 90, height: 90)), options: .inverse)
            e.fill(Path(Rect3D(x: 0, y: 0, width: 128, height: 128)), with: .color(.red))
            // After the deepest clip ends, drawing in the clip one level up must still be limited by the first three.
            d.fill(Path(Rect3D(x: 0, y: 0, width: 128, height: 40)), with: .color(.blue))
            // And after all of them end, the first clip alone.
            a.fill(Path(Rect3D(x: 0, y: 100, width: 128, height: 28)), with: .color(.green))
        }
    }

    /// A circle, a donut filled even-odd, and a five-point star filled with the non-zero rule.
    static func fillShapes() -> DisplayList {
        record { c in
            background(&c)
            c.fill(Path(ellipseIn: Rect3D(x: 6, y: 6, width: 50, height: 50)), with: .color(.red))
            var donut = Path()
            donut.addEllipse(in: Rect3D(x: 70, y: 6, width: 50, height: 50))
            donut.addEllipse(in: Rect3D(x: 82, y: 18, width: 26, height: 26))
            c.fill(donut, with: .color(.blue), style: FillStyle(eoFill: true))
            var star = Path()
            let center = Point3D(x: 32, y: 96), radius = 28.0
            for i in 0 ..< 5 {
                let angle = -Double.pi / 2 + Double(i) * 4 * Double.pi / 5
                let p = Point3D(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
                if i == 0 { star.move(to: p) } else { star.addLine(to: p) }
            }
            star.closeSubpath()
            c.fill(star, with: .color(.green))
            var starEvenOdd = Path()
            for i in 0 ..< 5 {
                let angle = -Double.pi / 2 + Double(i) * 4 * Double.pi / 5
                let p = Point3D(x: 96 + radius * cos(angle), y: 96 + radius * sin(angle))
                if i == 0 { starEvenOdd.move(to: p) } else { starEvenOdd.addLine(to: p) }
            }
            starEvenOdd.closeSubpath()
            c.fill(starEvenOdd, with: .color(.orange), style: FillStyle(eoFill: true))
        }
    }

    /// The strokes of the `shapes` scene, a stroke under a non-uniform scale (an elliptical pen), and a thin hairline.
    static func strokes() -> DisplayList {
        record { c in
            background(&c)
            var line = Path()
            line.move(to: Point3D(x: 0, y: 0)); line.addLine(to: Point3D(x: 20, y: 0)); line.addLine(to: Point3D(x: 20, y: 14))
            let caps: [(LineCap, LineJoin)] = [(.butt, .miter), (.round, .round), (.square, .bevel)]
            for (i, (cap, join)) in caps.enumerated() {
                var context = c
                context.translateBy(x: 8 + Double(i) * 40, y: 10)
                context.stroke(line, with: .color(.black), style: StrokeStyle(lineWidth: 8, lineCap: cap, lineJoin: join))
            }
            c.stroke(Path(ellipseIn: Rect3D(x: 8, y: 40, width: 50, height: 30)), with: .color(.red), style: StrokeStyle(lineWidth: 3, dash: [6, 3]))
            var pen = c
            pen.translateBy(x: 90, y: 56)
            pen.scaleBy(x: 2.5, y: 0.6)
            pen.stroke(Path(ellipseIn: Rect3D(x: -12, y: -12, width: 24, height: 24)), with: .color(.blue), style: StrokeStyle(lineWidth: 6))
            c.stroke(Path { $0.move(to: Point3D(x: 8, y: 90)); $0.addLine(to: Point3D(x: 120, y: 118)) }, with: .color(.purple), style: StrokeStyle(lineWidth: 0.7))
        }
    }

    /// Every gradient kind with the repeat spread, and the other geometries: two-circle radial and angular with a start and end.
    static func gradientsMore() -> DisplayList {
        let g = Gradient(stops: [.init(color: .red, location: 0), .init(color: .white, location: 0.3), .init(color: .blue, location: 1)])
        return record { c in
            let cells: [(Double, Double, GraphicsContext.Shading)] = [
                (0, 0, .linearGradient(g, startPoint: Point3D(x: 8, y: 8), endPoint: Point3D(x: 30, y: 20), options: .repeat)),
                (64, 0, .radialGradient(g, center: Point3D(x: 96, y: 32), startRadius: 2, endRadius: 14, options: .repeat)),
                (0, 64, GraphicsContext.Shading(storage: .gradient(g, .radial2(Point3D(x: 20, y: 96), 4, Point3D(x: 44, y: 96), 20), []))),
                (64, 64, GraphicsContext.Shading(storage: .gradient(g, .angular(Point3D(x: 96, y: 96), Angle2D(degrees: 20), Angle2D(degrees: 200)), []))),
            ]
            for (x, y, shading) in cells {
                c.fill(Path(Rect3D(x: x + 2, y: y + 2, width: 60, height: 60)), with: shading)
            }
        }
    }

    /// Translucent shapes over a transparent surface.
    static func partialAlpha() -> DisplayList {
        record { c in
            c.fill(Path(Rect3D(x: 8, y: 8, width: 60, height: 60)), with: .color(Color(.sRGB, red: 0.9, green: 0.2, blue: 0.2, opacity: 0.5)))
            c.fill(Path(ellipseIn: Rect3D(x: 44, y: 40, width: 68, height: 68)), with: .color(Color(.sRGB, red: 0.2, green: 0.3, blue: 0.9, opacity: 0.4)))
        }
    }

    static func groupsOpacity() -> DisplayList {
        DisplayList(items: [
            effect(.opacity(0.5), [rect(8, 8, 40, 40), rect(28, 28, 40, 40, .blue)]),
            effect(.compositingGroup, [rect(72, 8, 40, 40, .green), rect(92, 28, 30, 30, .orange)]),
        ])
    }

    static func groupsMask() -> DisplayList {
        record { c in
            background(&c)
            c.clipToLayer(opacity: 0.8) { $0.fill(Path(ellipseIn: Rect3D(x: 20, y: 20, width: 88, height: 88)), with: .color(.white)) }
            c.fill(Path(Rect3D(x: 0, y: 0, width: 128, height: 128)), with: .linearGradient(Gradient(colors: [.red, .blue]), startPoint: .zero, endPoint: Point3D(x: 128, y: 128)))
        }
    }

    static func blend() -> DisplayList {
        record { c in
            background(&c)
            for i in 0 ..< 28 {
                let col = Double(i % 7) * 18, row = Double(i / 7) * 32
                var cell = c
                cell.fill(Path(Rect3D(x: col + 1, y: row + 1, width: 16, height: 30)), with: .linearGradient(Gradient(colors: [.blue, .yellow]), startPoint: Point3D(x: 0, y: row), endPoint: Point3D(x: 0, y: row + 32)))
                cell.blendMode = GraphicsContext.BlendMode(rawValue: i)
                cell.fill(Path(ellipseIn: Rect3D(x: col + 3, y: row + 5, width: 12, height: 22)), with: .color(.red))
            }
        }
    }

    static func effects() -> DisplayList {
        let shadow = GraphicsContext.Filter.shadow(color: .black.opacity(0.6), radius: 4, x: 4, y: 4)
        return DisplayList(items: [
            rect(0, 0, 128, 128, Color(.sRGB, white: 0.95)),
            effect(.filter(shadow), [rect(12, 12, 40, 40, .orange)]),
            effect(.filter(.blur(radius: 6)), [rect(72, 12, 40, 40, .purple)]),
            effect(.filter(.shadow(color: .blue, radius: 0, x: 6, y: 6, options: .shadowOnly)), [rect(12, 72, 40, 40, .green)]),
        ])
    }

    /// Wrapped, centered and truncated paragraphs in `tiny-test.ttf` (the glyphs are plain boxes, so only layout shows).
    static func textScene() -> DisplayList {
        let paragraph = "AIA AI IAA AAI IA AAA I"
        return record { c in
            background(&c)
            c.draw(text(paragraph), in: Rect3D(x: 4, y: 4, width: 56, height: 60))

            var centered = c
            centered.environment.multilineTextAlignment = .center
            centered.draw(text(paragraph).foregroundStyle(Color.blue), in: Rect3D(x: 68, y: 4, width: 56, height: 60))

            var truncated = c
            truncated.environment.lineLimit = 2
            truncated.draw(text(paragraph + " " + paragraph).foregroundStyle(Color.red), in: Rect3D(x: 4, y: 70, width: 56, height: 40))

            var middle = c
            middle.environment.lineLimit = 1
            middle.environment.truncationMode = .middle
            middle.draw(text(paragraph).underline(), in: Rect3D(x: 68, y: 70, width: 56, height: 20))

            var rotated = c
            rotated.translateBy(x: 100, y: 96)
            rotated.rotate(by: Angle2D(degrees: -30))
            rotated.draw(text("AIA AI").foregroundStyle(Color.green), at: Point3D(x: 0, y: 0), anchor: .topLeading)
        }
    }

    /// Images: nearest and bilinear scaling, nine-slice, tiling, a template with a tint, and a gray bitmap, over a background.
    static func images() -> DisplayList {
        let picture = Image(graphicsImage: testImage())
        return record { c in
            background(&c)
            c.fill(Path(Rect3D(x: 0, y: 0, width: 128, height: 64)), with: .color(Color(.sRGB, white: 0.3)))
            c.draw(picture.resizable().interpolation(.none), in: Rect3D(x: 4, y: 4, width: 32, height: 32))
            c.draw(picture.resizable().interpolation(.medium), in: Rect3D(x: 40, y: 4, width: 32, height: 32))
            c.draw(picture.resizable(capInsets: EdgeInsets(top: 2, leading: 2, bottom: 2, trailing: 2)).interpolation(.none), in: Rect3D(x: 76, y: 4, width: 48, height: 24))
            c.draw(picture.resizable(resizingMode: .tile).interpolation(.none), in: Rect3D(x: 4, y: 40, width: 40, height: 20))
            var tinted = c
            tinted.environment.foregroundStyle = AnyShapeStyle(Color.blue)
            tinted.draw(picture.resizable().interpolation(.none).renderingMode(.template), in: Rect3D(x: 52, y: 36, width: 24, height: 24))
            c.draw(Image(graphicsImage: grayImage()).resizable().interpolation(.none), in: Rect3D(x: 84, y: 40, width: 40, height: 10))
            var rotated = c
            rotated.translateBy(x: 32, y: 96)
            rotated.rotate(by: Angle2D(degrees: 20))
            rotated.draw(picture.resizable().interpolation(.medium), in: Rect3D(x: -20, y: -20, width: 40, height: 40))
            var faded = c
            faded.opacity = 0.5
            faded.draw(picture.resizable().interpolation(.none), in: Rect3D(x: 80, y: 76, width: 40, height: 40))
        }
    }

    static func imagePaint() -> DisplayList {
        let picture = Image(graphicsImage: testImage())
        return record { c in
            background(&c)
            c.fill(Path(Rect3D(x: 4, y: 4, width: 60, height: 50)), with: .style(ImagePaint(image: picture, scale: 2)))
            c.fill(Path(ellipseIn: Rect3D(x: 70, y: 10, width: 50, height: 50)), with: .style(ImagePaint(image: picture, sourceRect: Rect3D(x: 0, y: 0, width: 0.5, height: 0.5), scale: 3)))
        }
    }

    /// A row that draws an image and text with `.difference`, over a gradient.
    static func blendImageText() -> DisplayList {
        let picture = Image(graphicsImage: testImage())
        return record { c in
            background(&c)
            c.fill(Path(Rect3D(x: 0, y: 0, width: 128, height: 128)), with: .linearGradient(Gradient(colors: [.blue, .yellow]), startPoint: .zero, endPoint: Point3D(x: 128, y: 0)))
            var image = c
            image.blendMode = .difference
            image.draw(picture.resizable().interpolation(.none), in: Rect3D(x: 8, y: 8, width: 48, height: 48))
            var words = c
            words.blendMode = .difference
            words.draw(text("AIA AI IAA", size: 14).foregroundStyle(Color.white), in: Rect3D(x: 64, y: 8, width: 56, height: 48))
            var hue = c
            hue.blendMode = .hue
            hue.fill(Path(ellipseIn: Rect3D(x: 20, y: 70, width: 40, height: 40)), with: .color(.red))
            var softlight = c
            softlight.blendMode = .softLight
            softlight.draw(picture.resizable().interpolation(.medium), in: Rect3D(x: 70, y: 70, width: 48, height: 48))
        }
    }
}
