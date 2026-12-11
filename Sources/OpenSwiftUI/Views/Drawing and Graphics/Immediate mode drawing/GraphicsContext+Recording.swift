//
// GraphicsContext+Recording.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension GraphicsContext {
    // MARK: - Drawing

    func recordFill(_ path: Path, with shading: Shading, style: FillStyle) {
        guard Self.isRecordable(path) else { return }
        let bounds = path.boundingRect
        let resolved = shading.resolved(in: bounds, environment: environment)
        record(frame: bounds, .shape(path, resolved, .fill(style)))
    }

    func recordStroke(_ path: Path, with shading: Shading, style: StrokeStyle) {
        guard Self.isRecordable(path),
              style.lineWidth.isFinite, style.lineWidth >= 0,
              style.miterLimit.isFinite, style.miterLimit >= 0
        else { return }
        var style = style
        if !Self.isValid(dash: style.dash, phase: style.dashPhase) {
            style.dash = []
            style.dashPhase = 0
        }
        let bounds = path.boundingRect
        var frame = path.strokedPath(style).boundingRect
        if frame.isNull { frame = bounds }
        // The stroke is outlined by the backend, in user space, so a non-uniform scale keeps its elliptical pen.
        let resolved = shading.resolved(in: bounds, environment: environment)
        record(frame: frame, .shape(path, resolved, .stroke(style)))
    }

    func recordLayer(_ content: (inout GraphicsContext) throws -> Void) rethrows {
        let layer = Storage()
        var child = self
        child.storage = layer
        child.transform = .identity
        child.clipStack = []
        child.clipBox = nil
        child.filters = []
        child.opacity = 1
        child.blendMode = .normal
        try content(&child)
        let list = layer.displayList
        guard !list.items.isEmpty else { return }
        record(frame: Self.frame(of: list), effect: .identity, list: list)
    }

    /// Records a finished list as one layer, wrapped in the context's effects like any other drawing.
    func recordDisplayList(_ list: DisplayList) {
        guard !list.items.isEmpty else { return }
        record(frame: Self.frame(of: list), effect: .identity, list: list)
    }

    func recordImage(_ image: ResolvedImage, in rect: Rect3D) {
        guard let resolved = image.resolved, !resolved.image.isEmpty, !rect.isNull,
              rect.origin.x.isFinite, rect.origin.y.isFinite, rect.size.width.isFinite,
              rect.size.height.isFinite,
              rect.size.width > 0, rect.size.height > 0
        else { return }
        record(
            frame: rect, .image(resolved.image, resolved.drawing(in: rect, environment: environment)),
        )
    }

    func recordText(_ text: ResolvedText, origin: Point3D, width: Double?) {
        guard origin.x.isFinite, origin.y.isFinite else { return }
        let layout = text.layout(width: width.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil })
        guard !layout.lines.isEmpty else { return }
        // Text laid out in a given width is placed inside it, so the frame spans the widest of the two.
        let frame = Rect3D(
            origin: origin,
            size: Size3D(
                width: max(layout.size.width, width.flatMap { $0.isFinite ? $0 : nil } ?? 0),
                height: layout.size.height, depth: 0,
            ),
        )
        var copy = text
        copy.recorded = ResolvedText.Recorded(
            layout: layout,
            shading: text.shading.resolved(in: frame, environment: environment),
            partShadings: text.parts.map { part in
                part.style.color.map { Shading.color($0).resolved(in: frame, environment: environment) }
            },
        )
        record(frame: frame, .text(copy, origin: origin))
    }

    // MARK: - Clipping

    mutating func pushClip(_ path: Path, style: FillStyle, options: ClipOptions) {
        guard Self.isRecordable(path) || path.isEmpty else { return }
        let moved = path.applying(transform)
        clipStack.append(.path(moved, style, options))
        if !options.contains(.inverse) {
            let box = path.isEmpty ? Rect3D(x: 0, y: 0, width: 0, height: 0) : moved.boundingRect
            clipBox = clipBox.map { Self.intersection($0, box) } ?? box
        }
    }

    mutating func pushMask(
        opacity: Double, options: ClipOptions, content: (inout GraphicsContext) throws -> Void,
    ) rethrows {
        let layer = Storage()
        var child = self
        child.storage = layer
        child.clipStack = []
        child.clipBox = nil
        child.filters = []
        child.opacity = 1
        child.blendMode = .normal
        try content(&child)
        var list = layer.displayList
        let amount = opacity.isNaN ? 1 : min(max(opacity, 0), 1)
        if amount < 1 {
            list = DisplayList(items: [
                DisplayList.Item(frame: Self.frame(of: list), value: .effect(.opacity(amount), list)),
            ])
        }
        clipStack.append(.mask(list, options))
    }

    // MARK: - Filters

    mutating func appendFilter(_ filter: Filter, options: FilterOptions) {
        guard filter.isFinite else { return }
        var filter = filter
        filter.filterOptions = options
        filters.append(filter)
    }

    // MARK: - Clip bounds

    func computeClipBoundingRect() -> Rect3D {
        let root = clipBox ?? Rect3D(x: 0, y: 0, width: size.width, height: size.height)
        guard let inverse = transform.inverted() else { return .zero }
        return inverse.apply(to: root)
    }

    // MARK: - Wrapping

    /// Appends content wrapped in the copy's effects, in the canonical order.
    private func record(frame: Rect3D, _ value: DisplayList.Content.Value) {
        let item = DisplayList.Item(frame: frame, value: .content(DisplayList.Content(value)))
        storage.append(wrapped(item, frame: frame))
    }

    private func record(frame: Rect3D, effect: DisplayList.Effect, list: DisplayList) {
        let item = DisplayList.Item(frame: frame, value: .effect(effect, list))
        storage.append(wrapped(item, frame: frame))
    }

    /// Outer → inner: clips, filters, blend mode, opacity, transform, content.
    private func wrapped(_ inner: DisplayList.Item, frame: Rect3D) -> DisplayList.Item {
        var item = inner
        var frame = frame
        func wrap(_ effect: DisplayList.Effect, frame newFrame: Rect3D? = nil) {
            frame = newFrame ?? frame
            item = DisplayList.Item(frame: frame, value: .effect(effect, DisplayList(items: [item])))
        }
        if transform != .identity {
            wrap(.transform(transform), frame: transform.apply(to: frame))
        }
        if opacity < 1 { wrap(.opacity(opacity)) }
        if blendMode != .normal { wrap(.blendMode(blendMode)) }
        for filter in filters.reversed() { wrap(.filter(filter)) }
        for entry in clipStack.reversed() {
            switch entry {
            case let .path(path, style, options): wrap(.clip(path, style, options))
            case let .mask(list, options): wrap(.mask(list, options))
            }
        }
        return item
    }

    // MARK: - Helpers

    /// Whether the path has something to draw and only finite coordinates.
    static func isRecordable(_ path: Path) -> Bool {
        guard !path.isEmpty else { return false }
        return path.points.allSatisfy { $0.x.isFinite && $0.y.isFinite }
    }

    static func isValid(dash: [Double], phase: Double) -> Bool {
        guard phase.isFinite, dash.allSatisfy({ $0.isFinite && $0 >= 0 }) else { return false }
        return dash.reduce(0, +) > 0
    }

    /// The overlap of two rectangles, or an empty rectangle when they do not meet.
    static func intersection(_ a: Rect3D, _ b: Rect3D) -> Rect3D {
        let minX = max(a.minX, b.minX)
        let maxX = min(a.maxX, b.maxX)
        let minY = max(a.minY, b.minY)
        let maxY = min(a.maxY, b.maxY)
        guard minX < maxX, minY < maxY else { return Rect3D(x: 0, y: 0, width: 0, height: 0) }
        return Rect3D(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// The union of the frames of a list.
    static func frame(of list: DisplayList) -> Rect3D {
        var result: Rect3D?
        for item in list.items where !item.frame.isNull {
            guard let current = result else {
                result = item.frame
                continue
            }
            let minX = min(current.minX, item.frame.minX)
            let minY = min(current.minY, item.frame.minY)
            let maxX = max(current.maxX, item.frame.maxX)
            let maxY = max(current.maxY, item.frame.maxY)
            result = Rect3D(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        }
        return result ?? Rect3D(x: 0, y: 0, width: 0, height: 0)
    }
}
