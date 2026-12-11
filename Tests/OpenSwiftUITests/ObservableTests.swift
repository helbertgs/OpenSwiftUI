//
// ObservableTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

#if canImport(Observation)
    import Observation
    import OpenSpatial
    @testable import OpenSwiftUI
    import Testing

    @Observable
    private final class Settings {
        var enabled = false
        var title = "a"
    }

    @MainActor
    private final class Evaluations {
        var count = 0
    }

    private struct Reader: View {
        let settings: Settings
        let evaluations: Evaluations

        var body: some View {
            let _ = evaluations.count += 1
            settings.enabled ? Color.red : Color.blue
        }
    }

    @MainActor
    struct ObservableTests {
        private let size = Size3D(width: 10, height: 10)

        private func color(of graph: ViewGraph) -> Color.Resolved? {
            graph.updateOutputs(at: 0)
            for leaf in graph.displayList().0.leaves {
                if case let .color(color) = leaf.value { return color }
            }
            return nil
        }

        @Test func `body follows an observable property`() {
            let settings = Settings()
            let graph = ViewGraph(rootView: Reader(settings: settings, evaluations: Evaluations()), size: size)
            #expect(color(of: graph) == .of(.blue))

            settings.enabled = true

            #expect(color(of: graph) == .of(.red))
        }

        @Test func `body ignores properties it did not read`() {
            let settings = Settings()
            let evaluations = Evaluations()
            let graph = ViewGraph(rootView: Reader(settings: settings, evaluations: evaluations), size: size)
            _ = color(of: graph)
            let before = evaluations.count

            settings.title = "b"
            _ = color(of: graph)

            #expect(evaluations.count == before)
        }

        @Test func `body tracks again after each change`() {
            let settings = Settings()
            let graph = ViewGraph(rootView: Reader(settings: settings, evaluations: Evaluations()), size: size)
            _ = color(of: graph)

            settings.enabled = true
            #expect(color(of: graph) == .of(.red))
            settings.enabled = false
            #expect(color(of: graph) == .of(.blue))
        }

        @Test func `bindable creates bindings to properties`() {
            let settings = Settings()
            let bindable = Bindable(settings)

            let binding = bindable.enabled
            binding.wrappedValue = true

            #expect(settings.enabled)
            #expect(bindable.projectedValue.title.wrappedValue == "a")
        }

        @Test func `bindable projects itself`() {
            let settings = Settings()
            let bindable = Bindable(wrappedValue: settings)
            #expect(bindable.projectedValue.wrappedValue === settings)
        }
    }
#endif
