//
// OptionalAttributeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
struct OptionalAttributeTests {
    @Test func `default is none`() {
        let optional = OptionalAttribute<Int>()
        #expect(optional.isNone)
        #expect(optional.attribute == nil)
        #expect(optional.value == nil)
    }

    @Test func `nil attribute is none`() {
        #expect(OptionalAttribute<Int>(nil).isNone)
    }

    @Test func `wraps an attribute`() {
        let graph = Graph()
        let attribute = graph.input(7)
        let optional = OptionalAttribute(attribute)

        #expect(!optional.isNone)
        #expect(optional.attribute?.index == attribute.index)
        #expect(optional.value == 7)
    }

    @Test func `map transforms the target`() {
        let graph = Graph()
        let attribute = graph.input(3)
        let doubled = OptionalAttribute(attribute).map { source in graph.rule { source.wrappedValue * 2 } }

        #expect(doubled.value == 6)
        #expect(OptionalAttribute<Int>().map { source in graph.rule { source.wrappedValue * 2 } }.isNone)
    }

    @Test func `value inside A rule registers A dependency`() {
        let graph = Graph()
        let attribute = graph.input(1)
        let optional = OptionalAttribute(attribute)
        let reader = graph.rule { optional.value ?? -1 }
        #expect(reader.wrappedValue == 1)

        attribute.wrappedValue = 4

        #expect(reader.wrappedValue == 4)
    }
}
