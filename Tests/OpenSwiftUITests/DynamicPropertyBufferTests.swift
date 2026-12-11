//
// DynamicPropertyBufferTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

/// Records how often its boxes were updated and destroyed.
private final class Counters {
    var updates = 0
    var destroys = 0
}

private struct CounterBox: DynamicPropertyBox {
    let counters: Counters
    let newValue: Int

    func update(property: inout Probe, phase _: _GraphInputs.Phase) -> Bool {
        counters.updates += 1
        let changed = property.value != newValue
        property.value = newValue
        return changed
    }

    func destroy() { counters.destroys += 1 }
}

/// A dynamic property that registers a box for itself.
private struct Probe: DynamicProperty {
    nonisolated(unsafe) static var counters: Counters?
    nonisolated(unsafe) static var assigned = 42

    var value: Int = 0

    static func _makeProperty(in buffer: inout _DynamicPropertyBuffer, container _: _GraphValue<some Any>, fieldOffset: Int, inputs _: inout _GraphInputs) {
        buffer.append(CounterBox(counters: counters!, newValue: assigned), fieldOffset: fieldOffset)
    }
}

/// A user type that is a `DynamicProperty` because it holds one: uses the default recursive `_makeProperty`.
private struct Wrapper: DynamicProperty {
    var padding: UInt8 = 0
    var inner = Probe()
}

private struct PlainView {
    var title: String = ""
    var flag: Bool = false
    var probe = Probe()
    var wrapper = Wrapper()
    var other = Probe()
}

private struct NoProperties {
    var a = 1
    var b = "x"
}

@MainActor
struct DynamicPropertyBufferTests {
    private func makeBuffer<V>(_ type: V.Type, counters: Counters) -> _DynamicPropertyBuffer {
        Probe.counters = counters
        let graph = Graph()
        let environment = graph.input(EnvironmentValues())
        var inputs = _GraphInputs.makeRoot(graph: graph, environment: environment, transaction: Transaction())
        let container = _GraphValue<V>(attribute: Attribute<V>(index: 0, graph: graph))
        return _DynamicPropertyBuffer.make(for: type, container: container, inputs: &inputs)
    }

    @Test func `registers every dynamic property including nested ones`() throws {
        let buffer = makeBuffer(PlainView.self, counters: Counters())

        #expect(buffer.count == 3)
        #expect(try buffer.offsets == [
            #require(MemoryLayout<PlainView>.offset(of: \PlainView.probe)),
            #require(MemoryLayout<PlainView>.offset(of: \PlainView.wrapper)) + #require(MemoryLayout<Wrapper>.offset(of: \Wrapper.inner)),
            #require(MemoryLayout<PlainView>.offset(of: \PlainView.other)),
        ])
    }

    @Test func `types without dynamic properties get an empty buffer`() {
        let buffer = makeBuffer(NoProperties.self, counters: Counters())
        #expect(buffer.count == 0)
        var view = NoProperties()
        #expect(!buffer.update(container: &view, phase: .inserted))
    }

    @Test func `update rewrites the fields in the container`() {
        let counters = Counters()
        Probe.assigned = 7
        let buffer = makeBuffer(PlainView.self, counters: counters)
        var view = PlainView()

        let changed = buffer.update(container: &view, phase: .inserted)

        #expect(changed)
        #expect(view.probe.value == 7)
        #expect(view.wrapper.inner.value == 7)
        #expect(view.other.value == 7)
        #expect(view.title == "" && !view.flag, "other fields are untouched")
        #expect(counters.updates == 3)
        Probe.assigned = 42
    }

    @Test func `update reports no change when values are the same`() {
        let counters = Counters()
        Probe.assigned = 5
        let buffer = makeBuffer(PlainView.self, counters: counters)
        var view = PlainView()
        buffer.update(container: &view, phase: .inserted)

        let changed = buffer.update(container: &view, phase: .inserted)

        #expect(!changed)
        Probe.assigned = 42
    }

    @Test func `destroy calls every box`() {
        let counters = Counters()
        let buffer = makeBuffer(PlainView.self, counters: counters)

        buffer.destroy()

        #expect(counters.destroys == 3)
    }

    @Test func `storage size is the memory layout size`() {
        #expect(Probe._propertyStorageSize == MemoryLayout<Probe>.size)
        #expect(Wrapper._propertyStorageSize == MemoryLayout<Wrapper>.size)
        #expect(Probe._propertyBehaviors == 0)
    }
}
