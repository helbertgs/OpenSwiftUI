//
// HitTestTree.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// The identity of a target between frames: the index of the attribute of the view that declared it.
struct HitTestID: Hashable, Sendable {
    var rawValue: Int
}

/// The region of a target.
enum HitTestShape {
    /// The frame the layout gave the view.
    case frame
    /// A path in root coordinates (`contentShape`).
    case path(Path, eoFill: Bool)
    /// The target has no region of its own; its children are tested.
    case none
}

/// A target the keyboard focus can go to.
struct FocusTarget {
    var binding: FocusBinding?
}

/// What a scrollable target does with the wheel.
struct ScrollHandler {
    /// Scrolls by `dx`, `dy` points of wheel travel. Returns whether it moved: `false` at the limit, so the parent gets the event.
    var scrollBy: @MainActor (_ dx: Double, _ dy: Double) -> Bool
}

/// What a target does with the input it receives (ADR 0003, sections 3 to 7).
struct HitTestHandlers {
    struct Tap {
        var count: Int
        var action: @MainActor () -> Void
    }

    var taps: [Tap] = []
    var hover: (@MainActor (Bool) -> Void)?
    var gestures: [GestureEntry] = []
    var focus: FocusTarget?
    var keyPresses: [KeyPressHandler] = []
    var submit: (@MainActor () -> Void)?
    var scroll: ScrollHandler?
    var scrollPhase: (@MainActor (ScrollPhase, ScrollPhase) -> Void)?
    var isEmpty: Bool {
        taps.isEmpty && hover == nil && gestures.isEmpty && focus == nil && keyPresses.isEmpty && submit == nil
            && scroll == nil && scrollPhase == nil
    }
}

/// One target of the tree: the region of a view that reacts to input, and what is under it.
struct HitTestNode {
    var id: HitTestID
    /// The frame of the view, in points, in root coordinates.
    var frame: Rect3D
    var shape: HitTestShape = .frame
    /// `false` for `allowsHitTesting(false)`: neither the node nor its children are hit.
    var allowsHitTesting = true
    /// `true` when what is outside the frame does not take part (a scroll view clips its content).
    var clipsToFrame = false
    /// `true` for a node made by `contentShape`: the next handler modifier takes its shape.
    var isShapeOverride = false
    var handlers = HitTestHandlers()
    /// In z order: the last child is the one on top.
    var children: [HitTestNode] = []

    /// Whether `point` is in the node's own region.
    func contains(_ point: Point3D) -> Bool {
        switch shape {
        case .frame: frame.contains(point)
        case let .path(path, eoFill): path.contains(point, eoFill: eoFill)
        case .none: false
        }
    }

    /// The targets under `point` that have handlers, from the deepest to the root.
    ///
    /// Of overlapping siblings only the one on top is hit. A node that is hit but has no handler is not listed.
    func targets(at point: Point3D) -> [HitTestNode] {
        guard allowsHitTesting else { return [] }
        if clipsToFrame, !frame.contains(point) { return [] }
        var result: [HitTestNode] = []
        for child in children.reversed() {
            let hits = child.targets(at: point)
            if !hits.isEmpty {
                result = hits
                break
            }
        }
        if contains(point), !handlers.isEmpty {
            var node = self
            node.children = []
            result.append(node)
        }
        return result
    }
}

extension HitTestNode {
    /// The nodes the keyboard focus can go to, in tree order (declaration order, in depth).
    func focusTargets() -> [HitTestNode] {
        guard allowsHitTesting else { return [] }
        var result: [HitTestNode] = []
        if handlers.focus != nil {
            var node = self
            node.children = []
            result.append(node)
        }
        for child in children { result += child.focusTargets() }
        return result
    }

    /// The nodes from the one with `id` to the root, or `nil` when there is none.
    func path(to id: HitTestID) -> [HitTestNode]? {
        var node = self
        node.children = []
        if self.id == id { return [node] }
        for child in children {
            if var path = child.path(to: id) {
                path.append(node)
                return path
            }
        }
        return nil
    }

    /// The node moved by `dx`, `dy` points, with everything under it (`offset`).
    func translated(dx: Double, dy: Double) -> HitTestNode {
        var node = self
        node.frame = Rect3D(
            origin: Point3D(x: frame.origin.x + dx, y: frame.origin.y + dy, z: frame.origin.z),
            size: frame.size,
        )
        if case let .path(path, eoFill) = shape {
            node.shape = .path(path.applying(.translation(x: dx, y: dy)), eoFill: eoFill)
        }
        node.children = children.map { $0.translated(dx: dx, dy: dy) }
        return node
    }

    /// `self` with `node` joined: the result is `self` when `node` is `nil`.
    func merged(into children: [HitTestNode]) -> HitTestNode {
        var copy = self
        copy.children = children
        return copy
    }
}

/// The targets of a window at one moment, in points.
struct HitTestTree {
    var root: HitTestNode?

    /// The targets under `point`, from the deepest to the root.
    func targets(at point: Point3D) -> [HitTestNode] {
        root?.targets(at: point) ?? []
    }
}

extension Rect3D {
    /// Whether the rectangle contains the point (edges included).
    func contains(_ point: Point3D) -> Bool {
        point.x >= origin.x && point.x <= origin.x + size.width && point.y >= origin.y
            && point.y <= origin.y + size.height
    }
}
