//
// DisplayListModelTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSpatial
@testable import OpenSwiftUI
import Synchronization
import Testing

@Suite("DisplayListModel")
struct DisplayListModelTests {
    static func item(_ value: DisplayList.Item.Value, frame: Rect3D = Rect3D(x: 0, y: 0, width: 1, height: 1)) -> DisplayList.Item {
        DisplayList.Item(frame: frame, version: .init(value: 1), identity: .init(value: 2), value: value)
    }

    static func tree(opacity: Double = 0.5, red: Double = 1) -> DisplayList {
        let color = Color.Resolved(red: red, green: 0, blue: 0)
        let content = item(.content(.init(.color(color), seed: .init(value: 3))))
        let inner = item(.effect(.opacity(opacity), DisplayList(items: [content])))
        return DisplayList(items: [item(.effect(.transform(.identity), DisplayList(items: [inner])))])
    }

    @Test func `equal trees are equal`() {
        #expect(Self.tree() == Self.tree())
    }

    @Test func `differences deep in the tree break equality`() {
        #expect(Self.tree() != Self.tree(opacity: 0.25))
        #expect(Self.tree() != Self.tree(red: 0.5))
        #expect(DisplayList() == DisplayList(items: []))
        #expect(Self.tree() != DisplayList())
    }

    @Test func `content carries shapes`() {
        let path = Path(Rect3D(x: 0, y: 0, width: 4, height: 4))
        let shape = DisplayList.Content.Value.shape(path, .color(.init(red: 0, green: 0, blue: 1)), .fill(FillStyle()))
        #expect(shape == shape)
        #expect(shape != .shape(path, .color(.init(red: 0, green: 0, blue: 1)), .stroke(StrokeStyle())))
    }

    @Test func `effects compare by payload`() {
        #expect(DisplayList.Effect.opacity(1) == .opacity(1))
        #expect(DisplayList.Effect.opacity(1) != .opacity(0.5))
        #expect(DisplayList.Effect.blendMode(.multiply) != .blendMode(.screen))
        #expect(DisplayList.Effect.compositingGroup != .identity)
        #expect(DisplayList.Effect.mask(Self.tree(), []) == .mask(Self.tree(), []))
    }

    @Test func `versions increase on one thread`() {
        let a = DisplayList.Version.next()
        let b = DisplayList.Version.next()
        #expect(a < b)
        let x = DisplayList.Identity.next()
        #expect(x != DisplayList.Identity.next())
    }

    @Test func `concurrent versions are distinct`() {
        let versions = Mutex<[Int]>([])
        let identities = Mutex<[Int]>([])
        DispatchQueue.concurrentPerform(iterations: 1000) { _ in
            let v = DisplayList.Version.next().value
            let i = DisplayList.Identity.next().value
            versions.withLock { $0.append(v) }
            identities.withLock { $0.append(i) }
        }
        #expect(versions.withLock { Set($0).count } == 1000)
        #expect(identities.withLock { Set($0).count } == 1000)
    }

    @Test func `items draw fresh stamps by default`() {
        let a = DisplayList.Item(frame: .zero, value: .empty)
        let b = DisplayList.Item(frame: .zero, value: .empty)
        #expect(a.version < b.version)
        #expect(a.identity != b.identity)
        #expect(a != b)
    }
}
