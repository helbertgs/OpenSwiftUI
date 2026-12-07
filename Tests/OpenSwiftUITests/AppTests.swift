import Testing
@testable import OpenSwiftUI
//import SwiftUI

class AppTests {
    @MainActor @Test func createDefaultWindow() {
        let window = Window("title", id: "id") {
            Color.red
        }

        let outputs = makeSUT(window)

        #expect(outputs.id.wrappedValue == "id")
        #expect(outputs.title.wrappedValue?._resolveTitle() == "title")
        #expect(outputs.position.wrappedValue == .zero)
        #expect(outputs.size.wrappedValue == .zero)
    }

    @MainActor @Test func createWindowWithDefaultSizeChanged() {
        let window = Window("title", id: "id") {
            Color.red
        }
        .defaultSize(Size3D(width: 900, height: 450))

        let outputs = makeSUT(window)

        #expect(outputs.id.wrappedValue == "id")
        #expect(outputs.title.wrappedValue?._resolveTitle() == "title")
        #expect(outputs.position.wrappedValue == .zero)
        #expect(outputs.size.wrappedValue == Size3D(width: 900, height: 450))
    }

    @MainActor
    private func makeSUT<S>(_ window: S) -> _SceneOutputs where S : Scene {
        let graph = Graph()
        let scene = _GraphValue(attribute: graph.input(window))
        let inputs = _SceneInputs(graph: graph)
        let outputs = S._makeScene(scene: scene, inputs: inputs)

        return outputs
    }
}

struct WindowGroupRootContent<Content> : View where Content : View {
    var body: some View {
        lazy()
    }

    var lazy: () -> Content

    init(lazy: @escaping () -> Content) {
        self.lazy = lazy
    }
}

extension View {
    @MainActor func mirroring() -> some View {
        let mirror = Mirror(reflecting: self)

        mirror.children.forEach { child in
            print("\(child.label ?? ""): \(type(of: child.value)) = \(child.value)")
        }

        return self
    }
}

extension Scene {
    @MainActor func mirroring() -> some Scene {
        let mirror = Mirror(reflecting: self)

        mirror.children.forEach { child in
            print("\(child.label ?? ""): \(type(of: child.value)) = \(child.value)")
        }

        return self
    }
}
