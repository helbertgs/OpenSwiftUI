@testable import OpenSwiftUI
import Testing

// import SwiftUI

class AppTests {
    @MainActor @Test func `create default window`() {
        let window = Window("title", id: "id") {
            Color.red
        }

        let fixture = makeSUT(window)
        let outputs = fixture.outputs

        #expect(outputs.id.wrappedValue == "id")
        #expect(outputs.title.wrappedValue?._resolveTitle() == "title")
        #expect(outputs.position.wrappedValue == .zero)
        #expect(outputs.size.wrappedValue == .zero)
    }

    @MainActor @Test func `create window with default size changed`() {
        let window = Window("title", id: "id") {
            Color.red
        }
        .defaultSize(Size3D(width: 900, height: 450))

        let fixture = makeSUT(window)
        let outputs = fixture.outputs

        #expect(outputs.id.wrappedValue == "id")
        #expect(outputs.title.wrappedValue?._resolveTitle() == "title")
        #expect(outputs.position.wrappedValue == .zero)
        #expect(outputs.size.wrappedValue == Size3D(width: 900, height: 450))
    }

    @MainActor
    private func makeSUT<S: Scene>(_ window: S) -> SceneFixture<S> {
        SceneFixture(window)
    }
}

struct WindowGroupRootContent<Content: View>: View {
    var body: some View {
        lazy()
    }

    var lazy: () -> Content
}

@MainActor
extension View {
    func mirroring() -> some View {
        let mirror = Mirror(reflecting: self)

        for child in mirror.children {
            print("\(child.label ?? ""): \(type(of: child.value)) = \(child.value)")
        }

        return self
    }
}

@MainActor
extension Scene {
    func mirroring() -> some Scene {
        let mirror = Mirror(reflecting: self)

        for child in mirror.children {
            print("\(child.label ?? ""): \(type(of: child.value)) = \(child.value)")
        }

        return self
    }
}
