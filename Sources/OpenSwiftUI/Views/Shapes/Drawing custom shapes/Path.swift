import Foundation
import Synchronization
@_exported import OpenSpatial

/// Process-wide counter that hands out `Path` identity tokens.
private let pathTokenCounter = Atomic<Int>(0)

/// The outline of a 2D shape.
///
/// A path is stored as two flat arrays (element kinds and points), so appending an element is O(1).
/// Every mutation gives the path a new identity ``token``. Copies share the token until one of them changes,
/// which lets caches key on a path without comparing its geometry.
public struct Path : Equatable, Sendable {

    // MARK: - Storage

    /// The kind of one stored element. `move` and `line` use one point, `quadCurve` two (control, end),
    /// `curve` three (control 1, control 2, end) and `close` none.
    package enum Kind : UInt8, Sendable {
        case move, line, quadCurve, curve, close

        var pointCount: Int {
            switch self {
                case .move, .line: 1
                case .quadCurve: 2
                case .curve: 3
                case .close: 0
            }
        }
    }

    package private(set) var kinds: [Kind] = []
    package private(set) var points: [Point3D] = []

    /// Identifies the geometry. It changes on every mutation and is shared by unmutated copies.
    package private(set) var token: Int = Path.makeToken()

    /// The point where the next element starts, or `nil` for an empty path.
    public private(set) var currentPoint: Point3D?

    private var subpathStart: Point3D?

    private static func makeToken() -> Int {
        pathTokenCounter.add(1, ordering: .relaxed).newValue
    }

    private mutating func didMutate() {
        token = Path.makeToken()
    }

    // MARK: - Creating a path

    /// Creates an empty path.
    public init() {
    }

    /// Creates a path by running `callback` on an empty path.
    public init(_ callback: (inout Path) -> Void) {
        callback(&self)
    }

    /// Creates a path containing a rectangle: `move, line, line, line, close`, starting at the minimum corner.
    public init(_ rect: Rect3D) {
        addRect(rect)
    }

    /// Creates a path as an ellipse within the given rectangle.
    ///
    /// The ellipse is approximated by four cubic Bézier curves and forms one closed subpath.
    public init(ellipseIn rect: Rect3D) {
        addEllipse(in: rect)
    }

    /// Creates a path as a rounded rectangle with a uniform corner radius.
    public init(roundedRect rect: Rect3D, cornerRadius: Double, style: RoundedCornerStyle = .continuous) {
        addRoundedRect(in: rect, cornerRadius: cornerRadius, style: style)
    }

    /// Creates a path as a rounded rectangle with the given corner size.
    public init(roundedRect rect: Rect3D, cornerSize: Size3D, style: RoundedCornerStyle = .continuous) {
        addRoundedRect(in: rect, cornerSize: cornerSize, style: style)
    }

    /// Creates a path as a rounded rectangle with a different radius for each corner.
    public init(roundedRect rect: Rect3D, cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) {
        addRoundedRect(in: rect, cornerRadii: cornerRadii, style: style)
    }

    // MARK: - Getting the path’s characteristics

    /// A Boolean value that indicates whether the path contains no elements.
    public var isEmpty: Bool {
        kinds.isEmpty
    }

    /// A rectangle that bounds the path: the tight bounds of every curve, not of its control points.
    ///
    /// An empty path returns ``Rect3D/null``.
    public var boundingRect: Rect3D {
        var box = Bounds()
        var cursor = 0
        var current = Point3D.zero
        for kind in kinds {
            switch kind {
                case .move:
                    current = points[cursor]
                    box.include(current)
                case .line:
                    box.include(current)
                    current = points[cursor]
                    box.include(current)
                case .quadCurve:
                    let control = points[cursor], end = points[cursor + 1]
                    box.include(current)
                    box.include(end)
                    for t in Path.quadExtrema(current.x, control.x, end.x) + Path.quadExtrema(current.y, control.y, end.y) {
                        box.include(Path.quadPoint(current, control, end, t))
                    }
                    current = end
                case .curve:
                    let c1 = points[cursor], c2 = points[cursor + 1], end = points[cursor + 2]
                    box.include(current)
                    box.include(end)
                    for t in Path.cubicExtrema(current.x, c1.x, c2.x, end.x) + Path.cubicExtrema(current.y, c1.y, c2.y, end.y) {
                        box.include(Path.cubicPoint(current, c1, c2, end, t))
                    }
                    current = end
                case .close:
                    break
            }
            cursor += kind.pointCount
        }
        return box.rect
    }

    /// A textual representation of the path, in PostScript-like operators (`m`, `l`, `q`, `c`, `h`).
    public var description: String {
        var parts: [String] = []
        forEach { element in
            switch element {
                case .move(to: let p): parts.append("\(p.x) \(p.y) m")
                case .line(to: let p): parts.append("\(p.x) \(p.y) l")
                case .quadCurve(to: let p, control: let c): parts.append("\(c.x) \(c.y) \(p.x) \(p.y) q")
                case .curve(to: let p, control1: let c1, control2: let c2):
                    parts.append("\(c1.x) \(c1.y) \(c2.x) \(c2.y) \(p.x) \(p.y) c")
                case .closeSubpath: parts.append("h")
            }
        }
        return parts.joined(separator: " ")
    }

    /// Returns a Boolean value that indicates whether the path contains a specified point.
    ///
    /// - Parameters:
    ///   - point: The point to test.
    ///   - eoFill: When `true`, the even-odd rule decides; otherwise the non-zero winding rule does.
    public func contains(_ point: Point3D, eoFill: Bool = false) -> Bool {
        var crossings = 0
        var winding = 0
        for polyline in PathFlattener.flatten(self, tolerance: 0.05) where polyline.points.count > 1 {
            let polygon = polyline.points
            for index in polygon.indices {
                let a = polygon[index]
                let b = polygon[(index + 1) % polygon.count]
                if Path.isOnSegment(point, a, b) { return true }
                if (a.y > point.y) != (b.y > point.y) {
                    let x = a.x + (point.y - a.y) * (b.x - a.x) / (b.y - a.y)
                    if point.x < x {
                        crossings += 1
                        winding += b.y > a.y ? 1 : -1
                    }
                }
            }
        }
        return eoFill ? !crossings.isMultiple(of: 2) : winding != 0
    }

    // MARK: - Drawing a path

    /// Begins a new subpath at the specified point.
    public mutating func move(to end: Point3D) {
        if kinds.last == .move {
            points[points.count - 1] = end
        } else {
            kinds.append(.move)
            points.append(end)
        }
        currentPoint = end
        subpathStart = end
        didMutate()
    }

    /// Appends a straight line segment from the current point to the specified point.
    ///
    /// Without a current point, the line starts a subpath at `end`, as `CGPath` does.
    public mutating func addLine(to end: Point3D, transform: AffineTransform3D = .identity) {
        let end = transform.apply(to: end)
        guard currentPoint != nil else {
            move(to: end)
            return
        }
        beginSegment(fallbackStart: end)
        kinds.append(.line)
        points.append(end)
        currentPoint = end
        didMutate()
    }

    /// Adds a sequence of connected straight line segments.
    public mutating func addLines(_ lines: [Point3D], transform: AffineTransform3D = .identity) {
        guard let first = lines.first else { return }
        move(to: transform.apply(to: first))
        for point in lines.dropFirst() {
            addLine(to: point, transform: transform)
        }
    }

    /// Adds a quadratic Bézier curve to the path, with the specified end point and control point.
    public mutating func addQuadCurve(to end: Point3D, control: Point3D) {
        beginSegment(fallbackStart: control)
        kinds.append(.quadCurve)
        points.append(control)
        points.append(end)
        currentPoint = end
        didMutate()
    }

    /// Adds a cubic Bézier curve to the path, with the specified end point and control points.
    public mutating func addCurve(to end: Point3D, control1: Point3D, control2: Point3D) {
        beginSegment(fallbackStart: control1)
        kinds.append(.curve)
        points.append(control1)
        points.append(control2)
        points.append(end)
        currentPoint = end
        didMutate()
    }

    /// Closes and completes the current subpath. The current point becomes the start of that subpath.
    public mutating func closeSubpath() {
        guard let start = subpathStart, kinds.last != .close else { return }
        kinds.append(.close)
        currentPoint = start
        didMutate()
    }

    /// Adds a rectangular subpath: `move, line, line, line, close`, from the minimum corner.
    public mutating func addRect(_ rect: Rect3D, transform: AffineTransform3D = .identity) {
        let rect = rect.standardized
        let corners = [
            Point3D(x: rect.minX, y: rect.minY), Point3D(x: rect.maxX, y: rect.minY),
            Point3D(x: rect.maxX, y: rect.maxY), Point3D(x: rect.minX, y: rect.maxY),
        ].map { transform.apply(to: $0) }
        move(to: corners[0])
        for corner in corners.dropFirst() {
            addLine(to: corner)
        }
        closeSubpath()
    }

    /// Adds a sequence of rectangular subpaths.
    public mutating func addRects(_ rects: [Rect3D], transform: AffineTransform3D = .identity) {
        for rect in rects {
            addRect(rect, transform: transform)
        }
    }

    /// Adds an ellipse that fits inside the specified rectangle, as one closed subpath.
    public mutating func addEllipse(in rect: Rect3D, transform: AffineTransform3D = .identity) {
        let rect = rect.standardized
        let rx = rect.size.width / 2, ry = rect.size.height / 2
        let cx = rect.midX, cy = rect.midY
        let dx = Path.kappa * rx, dy = Path.kappa * ry
        func point(_ x: Double, _ y: Double) -> Point3D { transform.apply(to: Point3D(x: x, y: y)) }
        move(to: point(cx + rx, cy))
        addCurve(to: point(cx, cy + ry), control1: point(cx + rx, cy + dy), control2: point(cx + dx, cy + ry))
        addCurve(to: point(cx - rx, cy), control1: point(cx - dx, cy + ry), control2: point(cx - rx, cy + dy))
        addCurve(to: point(cx, cy - ry), control1: point(cx - rx, cy - dy), control2: point(cx - dx, cy - ry))
        addCurve(to: point(cx + rx, cy), control1: point(cx + dx, cy - ry), control2: point(cx + rx, cy - dy))
        closeSubpath()
    }

    /// Adds a rounded rectangle with a uniform corner radius, clamped to half of the shorter side.
    public mutating func addRoundedRect(in rect: Rect3D, cornerRadius: Double, style: RoundedCornerStyle = .continuous, transform: AffineTransform3D = .identity) {
        let radius = Path.clampedRadius(cornerRadius, in: rect)
        let radii = RectangleCornerRadii(topLeading: radius, topTrailing: radius, bottomLeading: radius, bottomTrailing: radius)
        addRoundedRect(in: rect, cornerRadii: radii, style: style, transform: transform)
    }

    /// Adds a rounded rectangle with the given corner size. Each side of the size is clamped to half of the matching side of `rect`.
    ///
    /// `style` is accepted for API parity: `.continuous` currently uses the same quarter-ellipse as `.circular`.
    public mutating func addRoundedRect(in rect: Rect3D, cornerSize: Size3D, style: RoundedCornerStyle = .continuous, transform: AffineTransform3D = .identity) {
        let rect = rect.standardized
        let cw = min(max(cornerSize.width, 0), rect.size.width / 2)
        let ch = min(max(cornerSize.height, 0), rect.size.height / 2)
        addRoundedRect(standardized: rect, widths: (cw, cw, cw, cw), heights: (ch, ch, ch, ch), transform: transform)
    }

    /// Adds a rounded rectangle with a different radius for each corner.
    ///
    /// Radii that overlap on one side are scaled down proportionally, as CSS does.
    public mutating func addRoundedRect(in rect: Rect3D, cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous, transform: AffineTransform3D = .identity) {
        let rect = rect.standardized
        let tl = max(cornerRadii.topLeading, 0), tr = max(cornerRadii.topTrailing, 0)
        let bl = max(cornerRadii.bottomLeading, 0), br = max(cornerRadii.bottomTrailing, 0)
        var factor = 1.0
        for (sum, side) in [(tl + tr, rect.size.width), (bl + br, rect.size.width), (tl + bl, rect.size.height), (tr + br, rect.size.height)] where sum > side {
            factor = min(factor, side / sum)
        }
        let r = (tl * factor, tr * factor, br * factor, bl * factor)
        addRoundedRect(standardized: rect, widths: r, heights: r, transform: transform)
    }

    /// Adds an arc of a circle. Angles go from +x toward +y, and `clockwise` keeps its CoreGraphics meaning:
    /// on a y-down screen, `clockwise: true` turns counter-clockwise visually.
    ///
    /// If the path has a current point, a line is added to the start of the arc.
    public mutating func addArc(center: Point3D, radius: Double, startAngle: Angle2D, endAngle: Angle2D, clockwise: Bool, transform: AffineTransform3D = .identity) {
        let start = startAngle.radians, end = endAngle.radians
        guard center.x.isFinite, center.y.isFinite, radius.isFinite, start.isFinite, end.isFinite else { return }
        let radius = abs(radius)
        let sweep = Path.arcSweep(from: start, to: end, clockwise: clockwise)
        addArc(center: center, radius: radius, start: start, sweep: sweep, transform: transform)
    }

    /// Adds an arc starting at `startAngle` and turning by `delta` (positive turns +x toward +y).
    public mutating func addRelativeArc(center: Point3D, radius: Double, startAngle: Angle2D, delta: Angle2D, transform: AffineTransform3D = .identity) {
        let start = startAngle.radians, delta = delta.radians
        guard center.x.isFinite, center.y.isFinite, radius.isFinite, start.isFinite, delta.isFinite else { return }
        addArc(center: center, radius: abs(radius), start: start, sweep: delta, transform: transform)
    }

    /// Adds an arc of a circle tangent to the lines from the current point to `tangent1End` and from `tangent1End` to `tangent2End`.
    ///
    /// Collinear points, or a radius of 0, add a straight line to `tangent1End`.
    public mutating func addArc(tangent1End: Point3D, tangent2End: Point3D, radius: Double, transform: AffineTransform3D = .identity) {
        guard radius.isFinite, tangent1End.x.isFinite, tangent1End.y.isFinite, tangent2End.x.isFinite, tangent2End.y.isFinite else { return }
        guard var start = currentPoint else {
            addLine(to: tangent1End, transform: transform)
            return
        }
        if let inverse = transform.inverted() {
            start = inverse.apply(to: start)
        }
        let incoming = Point3D(x: tangent1End.x - start.x, y: tangent1End.y - start.y)
        let outgoing = Point3D(x: tangent2End.x - tangent1End.x, y: tangent2End.y - tangent1End.y)
        let incomingLength = hypot(incoming.x, incoming.y)
        let outgoingLength = hypot(outgoing.x, outgoing.y)
        guard incomingLength > Double.ulpOfOne, outgoingLength > Double.ulpOfOne else {
            addLine(to: tangent1End, transform: transform)
            return
        }
        let first = Point3D(x: -incoming.x / incomingLength, y: -incoming.y / incomingLength)
        let second = Point3D(x: outgoing.x / outgoingLength, y: outgoing.y / outgoingLength)
        let dot = first.x * second.x + first.y * second.y
        let cross = first.x * second.y - first.y * second.x
        let angle = atan2(abs(cross), dot)
        let radius = abs(radius)
        guard radius > 0, angle > 1e-10, abs(.pi - angle) > 1e-10 else {
            addLine(to: tangent1End, transform: transform)
            return
        }
        let distance = radius / tan(angle / 2)
        let tangentStart = Point3D(x: tangent1End.x + first.x * distance, y: tangent1End.y + first.y * distance)
        let tangentEnd = Point3D(x: tangent1End.x + second.x * distance, y: tangent1End.y + second.y * distance)
        let bisector = hypot(first.x + second.x, first.y + second.y)
        guard bisector > Double.ulpOfOne else {
            addLine(to: tangent1End, transform: transform)
            return
        }
        let centerDistance = radius / sin(angle / 2)
        let center = Point3D(
            x: tangent1End.x + (first.x + second.x) / bisector * centerDistance,
            y: tangent1End.y + (first.y + second.y) / bisector * centerDistance
        )
        addArc(
            center: center, radius: radius,
            startAngle: Angle2D(radians: atan2(tangentStart.y - center.y, tangentStart.x - center.x)),
            endAngle: Angle2D(radians: atan2(tangentEnd.y - center.y, tangentEnd.x - center.x)),
            clockwise: cross > 0, transform: transform
        )
    }

    /// Appends another path, transformed by `transform`.
    public mutating func addPath(_ path: Path, transform: AffineTransform3D = .identity) {
        guard !path.isEmpty else { return }
        var cursor = 0
        for kind in path.kinds {
            let count = kind.pointCount
            let p = (0..<count).map { transform.apply(to: path.points[cursor + $0]) }
            switch kind {
                case .move: move(to: p[0])
                case .line: addLine(to: p[0])
                case .quadCurve: addQuadCurve(to: p[1], control: p[0])
                case .curve: addCurve(to: p[2], control1: p[0], control2: p[1])
                case .close: closeSubpath()
            }
            cursor += count
        }
    }

    // MARK: - Transforming a path

    /// Returns a path with every point transformed. Curves stay curves.
    public func applying(_ transform: AffineTransform3D) -> Path {
        var copy = Path()
        copy.kinds = kinds
        copy.points = points.map { transform.apply(to: $0) }
        copy.currentPoint = currentPoint.map { transform.apply(to: $0) }
        copy.subpathStart = subpathStart.map { transform.apply(to: $0) }
        return copy
    }

    /// Returns a path moved by `dx` and `dy`.
    public func offsetBy(dx: Double, dy: Double) -> Path {
        applying(.translation(x: dx, y: dy))
    }

    /// Returns the outline of this path stroked with `style`, to be filled with the non-zero rule.
    ///
    /// A line width of 0, or a negative or non-finite one, returns an empty path.
    public func strokedPath(_ style: StrokeStyle) -> Path {
        Stroker.Cache.shared.outline(of: self, style: style)
    }

    // MARK: - Operating over path elements

    /// Calls `body` with each element of the path, in insertion order.
    public func forEach(_ body: (Path.Element) -> Void) {
        var cursor = 0
        for kind in kinds {
            switch kind {
                case .move: body(.move(to: points[cursor]))
                case .line: body(.line(to: points[cursor]))
                case .quadCurve: body(.quadCurve(to: points[cursor + 1], control: points[cursor]))
                case .curve: body(.curve(to: points[cursor + 2], control1: points[cursor], control2: points[cursor + 1]))
                case .close: body(.closeSubpath)
            }
            cursor += kind.pointCount
        }
    }

    /// The elements of the path, in insertion order.
    package var elements: [Element] {
        var result: [Element] = []
        result.reserveCapacity(kinds.count)
        forEach { result.append($0) }
        return result
    }

    // MARK: - Equatable

    public static func == (lhs: Path, rhs: Path) -> Bool {
        lhs.token == rhs.token || (lhs.kinds == rhs.kinds && lhs.points == rhs.points)
    }
}

// MARK: - Building blocks

extension Path {

    /// 4/3 · tan(π/8): the control point offset of a quarter-circle cubic.
    fileprivate static let kappa = 0.5522847498307936

    fileprivate static func clampedRadius(_ radius: Double, in rect: Rect3D) -> Double {
        let rect = rect.standardized
        return min(max(radius, 0), min(rect.size.width, rect.size.height) / 2)
    }

    /// Makes sure a curve segment has a subpath to continue.
    ///
    /// Without a current point a subpath is started at `fallbackStart`; after a close it is started at the closed subpath's start.
    private mutating func beginSegment(fallbackStart: Point3D) {
        if currentPoint == nil {
            move(to: fallbackStart)
        } else if kinds.last == .close, let start = subpathStart {
            move(to: start)
        }
    }

    private mutating func addRoundedRect(standardized rect: Rect3D, widths w: (tl: Double, tr: Double, br: Double, bl: Double), heights h: (tl: Double, tr: Double, br: Double, bl: Double), transform: AffineTransform3D) {
        let minX = rect.minX, minY = rect.minY, maxX = rect.maxX, maxY = rect.maxY
        let k = Path.kappa
        func point(_ x: Double, _ y: Double) -> Point3D { transform.apply(to: Point3D(x: x, y: y)) }
        func line(to x: Double, _ y: Double) {
            let p = point(x, y)
            if currentPoint != p { addLine(to: p) }
        }
        move(to: point(minX + w.tl, minY))
        line(to: maxX - w.tr, minY)
        if w.tr > 0 && h.tr > 0 {
            addCurve(to: point(maxX, minY + h.tr), control1: point(maxX - w.tr + k * w.tr, minY), control2: point(maxX, minY + h.tr - k * h.tr))
        }
        line(to: maxX, maxY - h.br)
        if w.br > 0 && h.br > 0 {
            addCurve(to: point(maxX - w.br, maxY), control1: point(maxX, maxY - h.br + k * h.br), control2: point(maxX - w.br + k * w.br, maxY))
        }
        line(to: minX + w.bl, maxY)
        if w.bl > 0 && h.bl > 0 {
            addCurve(to: point(minX, maxY - h.bl), control1: point(minX + w.bl - k * w.bl, maxY), control2: point(minX, maxY - h.bl + k * h.bl))
        }
        if h.tl > 0 { line(to: minX, minY + h.tl) } // otherwise the left edge already ends at the start point
        if w.tl > 0 && h.tl > 0 {
            addCurve(to: point(minX + w.tl, minY), control1: point(minX, minY + h.tl - k * h.tl), control2: point(minX + w.tl - k * w.tl, minY))
        }
        closeSubpath()
    }

    private mutating func addArc(center: Point3D, radius: Double, start: Double, sweep: Double, transform: AffineTransform3D) {
        func onCircle(_ angle: Double) -> Point3D {
            Point3D(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
        }
        addLine(to: onCircle(start), transform: transform)
        guard sweep != 0, radius != 0 else { return }
        let segmentCount = max(1, Int(ceil(abs(sweep) / (.pi / 2) - 1e-12)))
        let step = sweep / Double(segmentCount)
        let scale = 4.0 / 3.0 * tan(step / 4.0)
        var from = start
        for _ in 0..<segmentCount {
            let to = from + step
            let a = onCircle(from), b = onCircle(to)
            let c1 = Point3D(x: a.x - scale * radius * sin(from), y: a.y + scale * radius * cos(from))
            let c2 = Point3D(x: b.x + scale * radius * sin(to), y: b.y - scale * radius * cos(to))
            addCurve(to: transform.apply(to: b), control1: transform.apply(to: c1), control2: transform.apply(to: c2))
            from = to
        }
    }

    fileprivate static func arcSweep(from start: Double, to end: Double, clockwise: Bool) -> Double {
        let raw = end - start
        guard raw != 0 else { return 0 }
        let full = 2 * Double.pi
        guard raw.isFinite, abs(raw) < full else { return clockwise ? -full : full }
        if clockwise { return raw > 0 ? raw - full : raw }
        return raw < 0 ? raw + full : raw
    }

    /// A growing bounding box that starts out null.
    private struct Bounds {
        var minX = Double.infinity, minY = Double.infinity
        var maxX = -Double.infinity, maxY = -Double.infinity

        mutating func include(_ p: Point3D) {
            minX = min(minX, p.x); minY = min(minY, p.y)
            maxX = max(maxX, p.x); maxY = max(maxY, p.y)
        }

        var rect: Rect3D {
            guard minX.isFinite, minY.isFinite, maxX.isFinite, maxY.isFinite else { return .null }
            return Rect3D(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        }
    }

    fileprivate static func isOnSegment(_ p: Point3D, _ a: Point3D, _ b: Point3D) -> Bool {
        let dx = b.x - a.x, dy = b.y - a.y
        let cross = (p.x - a.x) * dy - (p.y - a.y) * dx
        let tolerance = 1e-10 * max(1, max(abs(dx), abs(dy)))
        return abs(cross) <= tolerance
            && p.x >= min(a.x, b.x) - tolerance && p.x <= max(a.x, b.x) + tolerance
            && p.y >= min(a.y, b.y) - tolerance && p.y <= max(a.y, b.y) + tolerance
    }

    fileprivate static func quadExtrema(_ s: Double, _ c: Double, _ e: Double) -> [Double] {
        let denominator = s - 2 * c + e
        guard abs(denominator) > Double.ulpOfOne else { return [] }
        let t = (s - c) / denominator
        return t > 0 && t < 1 ? [t] : []
    }

    fileprivate static func cubicExtrema(_ s: Double, _ c1: Double, _ c2: Double, _ e: Double) -> [Double] {
        let a = -s + 3 * c1 - 3 * c2 + e
        let b = 2 * (s - 2 * c1 + c2)
        let c = c1 - s
        if abs(a) <= Double.ulpOfOne {
            guard abs(b) > Double.ulpOfOne else { return [] }
            let t = -c / b
            return t > 0 && t < 1 ? [t] : []
        }
        let discriminant = b * b - 4 * a * c
        guard discriminant >= 0 else { return [] }
        let root = discriminant.squareRoot()
        return [(-b + root) / (2 * a), (-b - root) / (2 * a)].filter { $0 > 0 && $0 < 1 }
    }

    fileprivate static func quadPoint(_ s: Point3D, _ c: Point3D, _ e: Point3D, _ t: Double) -> Point3D {
        let u = 1 - t
        return Point3D(x: u * u * s.x + 2 * u * t * c.x + t * t * e.x, y: u * u * s.y + 2 * u * t * c.y + t * t * e.y)
    }

    fileprivate static func cubicPoint(_ s: Point3D, _ c1: Point3D, _ c2: Point3D, _ e: Point3D, _ t: Double) -> Point3D {
        let u = 1 - t
        return Point3D(
            x: u * u * u * s.x + 3 * u * u * t * c1.x + 3 * u * t * t * c2.x + t * t * t * e.x,
            y: u * u * u * s.y + 3 * u * u * t * c1.y + 3 * u * t * t * c2.y + t * t * t * e.y
        )
    }
}
