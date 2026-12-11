//
// PropertyListTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

private enum FirstKey: PropertyListKey {
    static var defaultValue: Int { 0 }
}

private enum SecondKey: PropertyListKey {
    static var defaultValue: String { "" }
}

private enum ThirdKey: PropertyListKey {
    static var defaultValue: Bool { false }
}

/// `PropertyList` has value semantics: its nodes are shared between copies, so
/// a write must never be visible through another copy.
struct PropertyListTests {
    @Test func `unset key returns its default`() {
        let list = PropertyList()

        #expect(list[FirstKey.self] == 0)
        #expect(list[SecondKey.self] == "")
    }

    @Test func `written value is read back`() {
        var list = PropertyList()
        list[FirstKey.self] = 5

        #expect(list[FirstKey.self] == 5)
    }

    @Test func `overwriting A key does not change A copy`() {
        var original = PropertyList()
        original[FirstKey.self] = 1
        let copy = original

        original[FirstKey.self] = 2

        #expect(original[FirstKey.self] == 2)
        #expect(copy[FirstKey.self] == 1, "A copy must keep the value it had when it was taken")
    }

    @Test func `overwriting A key does not change the source of A copy`() {
        var original = PropertyList()
        original[FirstKey.self] = 1
        var copy = original

        copy[FirstKey.self] = 9

        #expect(copy[FirstKey.self] == 9)
        #expect(original[FirstKey.self] == 1, "Writing to a copy must not leak into the list it came from")
    }

    @Test func `overwriting A deep key keeps every other key`() {
        var list = PropertyList()
        list[FirstKey.self] = 1 // ends up deepest in the list
        list[SecondKey.self] = "a"
        list[ThirdKey.self] = true // head of the list
        let copy = list

        list[FirstKey.self] = 2

        #expect(list[FirstKey.self] == 2)
        #expect(list[SecondKey.self] == "a")
        #expect(list[ThirdKey.self] == true)

        #expect(copy[FirstKey.self] == 1)
        #expect(copy[SecondKey.self] == "a")
        #expect(copy[ThirdKey.self] == true)
    }

    @Test func `overwriting the head keeps every other key`() {
        var list = PropertyList()
        list[FirstKey.self] = 1
        list[SecondKey.self] = "a"
        let copy = list

        list[SecondKey.self] = "b"

        #expect(list[SecondKey.self] == "b")
        #expect(list[FirstKey.self] == 1)
        #expect(copy[SecondKey.self] == "a")
    }

    @Test func `overwriting A key does not grow the list`() {
        var list = PropertyList()
        list[FirstKey.self] = 1
        list[SecondKey.self] = "a"

        for value in 0 ..< 10 {
            list[FirstKey.self] = value
        }

        var nodes = 0
        var current = list.elements
        while let node = current {
            nodes += 1
            current = node.next
        }

        #expect(nodes == 2)
        #expect(list[FirstKey.self] == 9)
    }
}
