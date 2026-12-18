
import XCTest
import Testing
@testable import OpenSwiftUI

@MainActor
final class PreviewRegistryTests: XCTestCase {

    func testRegisterAndLookup() throws {
        let registry = PreviewRegistry()

        let descriptor = PreviewDescriptor(
            id: "home",
            name: "Home",
            sourceLocation: .init(
                file: "ContentView.swift",
                line: 10,
                column: 1
            ),
            factory: {
                AnyView(EmptyView())
            }
        )

        try registry.register(descriptor)

        XCTAssertEqual(registry.count, 1)
        XCTAssertEqual(registry.descriptor(for: "home")?.name, "Home")
    }

    func testDuplicateIdentifierIsRejected() throws {
        let registry = PreviewRegistry()

        let descriptor = PreviewDescriptor(
            id: "home",
            name: "Home",
            sourceLocation: .init(
                file: "ContentView.swift",
                line: 10,
                column: 1
            ),
            factory: {
                AnyView(EmptyView())
            }
        )

        try registry.register(descriptor)

        XCTAssertThrowsError(
            try registry.register(descriptor)
        ) { error in
            XCTAssertEqual(
                error as? OpenSwiftUI.PreviewRegistry.RegistryError,
                .duplicateIdentifier("home")
            )
        }
    }

    func testRegisterContentsIsAtomic() throws {
        let registry = PreviewRegistry()

        let existing = PreviewDescriptor(
            id: "home",
            name: "Home",
            sourceLocation: .init(
                file: "ContentView.swift",
                line: 10,
                column: 1
            ),
            factory: {
                AnyView(EmptyView())
            }
        )

        let newDescriptor = PreviewDescriptor(
            id: "settings",
            name: "Settings",
            sourceLocation: .init(
                file: "SettingsView.swift",
                line: 10,
                column: 1
            ),
            factory: {
                AnyView(EmptyView())
            }
        )

        try registry.register(existing)

        XCTAssertThrowsError(
            try registry.register(contentsOf: [
                newDescriptor,
                existing
            ])
        )

        XCTAssertEqual(registry.count, 1)
        XCTAssertNil(registry.descriptor(for: "settings"))
    }
}

/// Checks that a duplicate within a batch identifies the conflicting entry.
@Test @MainActor
func duplicateBatchIdentifierIsReportedAtomically() {
    let registry = PreviewRegistry()
    let descriptors = ["first", "duplicate", "duplicate"].map { id in
        PreviewDescriptor(
            id: id,
            name: id,
            sourceLocation: .init(file: "ContentView.swift", line: 1, column: 1),
            factory: { AnyView(EmptyView()) }
        )
    }

    #expect(throws: PreviewRegistry.RegistryError.duplicateIdentifier("duplicate")) {
        try registry.register(contentsOf: descriptors)
    }
    #expect(registry.count == 0)
}
