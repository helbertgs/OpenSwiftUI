//
// FieldDiscoveryTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

private struct Empty {}
private struct Flat { var a: Int; var b: String; var c: Bool }
private struct Padded { var flag: Bool; var number: Double; var small: Int8; var big: Int }
private struct Inner { var x: Int; var y: Double }
private struct Outer { var tag: UInt8; var inner: Inner; var name: String }
private struct Deep { var outer: Outer; var optional: Int?; var array: [Int] }
private struct Wrapper<T> { var value: T; var count: Int }
private final class Box { var value = 0 }
private struct WithReference { var box: Box; var flag: Bool }

@Suite("FieldDiscovery")
struct FieldDiscoveryTests {
    @Test func `empty struct has no fields`() {
        #expect(FieldReflection.fields(of: Empty.self).isEmpty)
    }

    @Test func `names follow declaration order`() {
        let names = FieldReflection.fields(of: Flat.self).map(\.name)
        #expect(names == ["a", "b", "c"])
    }

    @Test func `offsets and types match the memory layout`() throws {
        let fields = FieldReflection.fields(of: Padded.self)
        #expect(try fields.map(\.offset) == [
            #require(MemoryLayout<Padded>.offset(of: \Padded.flag)),
            #require(MemoryLayout<Padded>.offset(of: \Padded.number)),
            #require(MemoryLayout<Padded>.offset(of: \Padded.small)),
            #require(MemoryLayout<Padded>.offset(of: \Padded.big)),
        ])
        #expect(ObjectIdentifier(fields[1].type) == ObjectIdentifier(Double.self))
        #expect(ObjectIdentifier(fields[2].type) == ObjectIdentifier(Int8.self))
    }

    @Test func `nested fields are reported as one field`() throws {
        let fields = FieldReflection.fields(of: Outer.self)
        #expect(fields.map(\.name) == ["tag", "inner", "name"])
        #expect(ObjectIdentifier(fields[1].type) == ObjectIdentifier(Inner.self))
        #expect(try fields[1].offset == #require(MemoryLayout<Outer>.offset(of: \Outer.inner)))
    }

    @Test func `results are cached per type`() {
        let first = FieldReflection.fields(of: Deep.self)
        let second = FieldReflection.fields(of: Deep.self)
        #expect(first.map(\.name) == second.map(\.name))
        #expect(first.map(\.offset) == second.map(\.offset))
    }

    @Test func `generic types are specialized`() throws {
        let fields = FieldReflection.fields(of: Wrapper<String>.self)
        #expect(ObjectIdentifier(fields[0].type) == ObjectIdentifier(String.self))
        #expect(try fields[1].offset == #require(MemoryLayout<Wrapper<String>>.offset(of: \Wrapper<String>.count)))
    }

    @Test func `runtime and fallback agree`() {
        let corpus: [(label: String, value: Any, type: Any.Type)] = [
            ("Flat", Flat(a: 1, b: "x", c: true), Flat.self),
            ("Padded", Padded(flag: true, number: 1, small: 2, big: 3), Padded.self),
            ("Outer", Outer(tag: 1, inner: Inner(x: 1, y: 2), name: "n"), Outer.self),
            ("Deep", Deep(outer: Outer(tag: 1, inner: Inner(x: 1, y: 2), name: "n"), optional: nil, array: []), Deep.self),
            ("WithReference", WithReference(box: Box(), flag: true), WithReference.self),
            ("Wrapper", Wrapper(value: "s", count: 1), Wrapper<String>.self),
        ]
        for (label, value, type) in corpus {
            let runtime = FieldReflection.runtimeFields(of: type)
            let fallback = FieldReflection.fallbackFields(of: value)

            #expect(runtime.map(\.name) == fallback.map(\.name), "\(label) names")
            #expect(runtime.map(\.offset) == fallback.map(\.offset), "\(label) offsets")
            #expect(runtime.map { ObjectIdentifier($0.type) } == fallback.map { ObjectIdentifier($0.type) }, "\(label) types")
        }
    }
}
