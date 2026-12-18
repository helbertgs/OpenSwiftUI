import Foundation
@_spi(Preview) import OpenSwiftUI
import PreviewFixtureData
import Testing
@testable import PreviewConsumer

/// The registrations `#Preview` recorded for this package's module, in source order.
@MainActor
func fixtureRegistrations() -> [_PreviewRegistration] {
    PreviewSection.registrations()
        .filter { $0.descriptor.moduleName == "PreviewConsumer" }
        .sorted { $0.descriptor.sourceLocation.line < $1.descriptor.sourceLocation.line }
}

/// A registry holding the fixture's previews.
@MainActor
func fixtureRegistry() throws -> PreviewRegistry {
    let registry = PreviewRegistry()
    for registration in fixtureRegistrations() {
        try registry.register(registration.descriptor, explicitID: registration.explicitID, sourcePath: registration.sourcePath)
    }
    return registry
}

/// Verifies that an external package can render its OpenSwiftUI view.
@Test @MainActor
func rendersConsumerView() throws {
    let resource = try #require(FixtureResources.bundle.url(forResource: "fixture", withExtension: "png"))
    #expect(try Data(contentsOf: resource).starts(with: [0x89, 0x50, 0x4e, 0x47]))
    let renderer = ImageRenderer(content: FixtureView())
    #expect(renderer.image != nil)
}

/// Verifies that an external preview host can access raster frame metadata.
@Test @MainActor
func rendersConsumerFrame() throws {
    let preview = try #require(fixtureRegistrations().map(\.descriptor).first { $0.id == "named" })
    let frame = try ImageRenderer(content: preview.makeView()).renderPreviewFrame(generation: 2, sequence: 5)
    #expect(frame.width == 4 && frame.height == 4)
    #expect(frame.pixels.count == 64 && frame.bytesPerRow == 16)
    #expect(frame.generation == 2 && frame.sequence == 5)
    #expect(frame.pixelFormat == .rgba8 && frame.alphaMode == .premultiplied)
}

/// Verifies that preview metadata is accessible without constructing its view.
@Test @MainActor
func listsPreviewWithoutInvokingFactory() throws {
    var factoryCalls = 0
    let descriptor = PreviewDescriptor(
        id: "fixture",
        name: "Fixture",
        moduleName: "PreviewConsumer",
        sourceLocation: .init(file: "FixtureView.swift", line: 1, column: 1)
    ) {
        factoryCalls += 1
        return AnyView(FixtureView())
    }
    let registry = PreviewRegistry()
    try registry.register(descriptor)

    let listed = try #require(registry.all.first)
    #expect(listed.id == "fixture")
    #expect(listed.name == "Fixture")
    #expect(listed.moduleName == "PreviewConsumer")
    #expect(listed.sourceLocation.file == "FixtureView.swift")
    #expect(listed.sourceLocation.line == 1)
    #expect(listed.sourceLocation.column == 1)
    #expect(factoryCalls == 0)

    _ = listed.makeView()
    #expect(factoryCalls == 1)
}

/// Verifies compatibility with descriptors created without module metadata.
@Test @MainActor
func createsDescriptorWithoutModule() {
    let descriptor = PreviewDescriptor(
        id: "fixture",
        name: "Fixture",
        sourceLocation: .init(file: "FixtureView.swift", line: 1, column: 1)
    ) {
        AnyView(FixtureView())
    }

    #expect(descriptor.moduleName == nil)
}

/// Verifies that macros in one file record independent previews.
@Test @MainActor
func recordsTwoFileScopePreviews() throws {
    let registrations = fixtureRegistrations()
    let first = try #require(registrations.first { $0.descriptor.sourceLocation.line == 17 }).descriptor
    let second = try #require(registrations.first { $0.descriptor.sourceLocation.line == 21 }).descriptor

    #expect(first.id != second.id)
    #expect(first.sourceLocation.file == "PreviewConsumer/FixtureView.swift")
    _ = first.makeView()
    _ = second.makeView()
}

/// Verifies named and explicitly absent preview arguments.
@Test @MainActor
func recordsOptionalPreviewArguments() throws {
    let registrations = fixtureRegistrations()
    let namedEntry = try #require(registrations.first { $0.descriptor.sourceLocation.line == 26 })
    let absentEntry = try #require(registrations.first { $0.descriptor.sourceLocation.line == 30 })

    #expect(namedEntry.descriptor.id == "named")
    #expect(namedEntry.descriptor.name == "Named")
    #expect(absentEntry.descriptor.id.isEmpty == false)
    #expect(absentEntry.descriptor.name == "Preview 30")
    #expect(namedEntry.explicitID == "named")
    #expect(absentEntry.explicitID == nil)
    #expect(URL(fileURLWithPath: namedEntry.sourcePath).lastPathComponent == "FixtureView.swift")
    #expect(FileManager.default.fileExists(atPath: namedEntry.sourcePath))
    #expect(fixtureRegistrations().first { $0.descriptor.sourceLocation.line == 30 }?.descriptor.id == absentEntry.descriptor.id)
}

/// Verifies discovery does not construct preview views.
@Test @MainActor
func listsRecordedPreviewsWithoutConstructingViews() throws {
    let before = FixtureProbe.constructions
    let previews = fixtureRegistrations().map(\.descriptor)
    #if DEBUG
    #expect(previews.map(\.sourceLocation.line) == [17, 21, 26, 30, 35])
    #else
    #expect(previews.map(\.sourceLocation.line) == [17, 21, 26, 30])
    #endif
    #expect(Set(previews.map(\.id)).count == previews.count)
    #expect(FixtureProbe.constructions == before)

    _ = try #require(previews.first).makeView()
    #expect(FixtureProbe.constructions == before + 1)
}

/// Verifies that duplicate identifiers fail before constructing views.
@Test @MainActor
func rejectsDuplicateIdentifiers() throws {
    let previews = fixtureRegistrations().map(\.descriptor)
    let first = try #require(previews.first)
    let second = try #require(previews.dropFirst().first)
    let before = FixtureProbe.constructions

    #expect(throws: PreviewRegistry.RegistryError.duplicateIdentifier(second.id)) {
        try PreviewRegistry().register(contentsOf: [first, second, second])
    }
    #expect(FixtureProbe.constructions == before)
}

/// Verifies restoration prefers explicit identifiers and reports ambiguity.
@Test @MainActor
func restoresSelectionWithoutGuessing() throws {
    let registry = try fixtureRegistry()
    let entries = fixtureRegistrations()
    let derived = entries.filter { $0.explicitID == nil }.map(\.descriptor.id)
    let first = try #require(derived.first)
    let firstDescriptor = try #require(entries.first?.descriptor)
    let before = FixtureProbe.constructions
    let invalidRegistry = PreviewRegistry()
    #expect(throws: PreviewRegistry.RegistryError.invalidExplicitIdentifier("different")) {
        try invalidRegistry.register(firstDescriptor, explicitID: "different")
    }
    #expect(invalidRegistry.count == 0)
    #expect(try registry.resolveSelection(explicitID: "named", candidateIDs: derived).id == "named")
    #expect(try registry.resolveSelection(explicitID: nil, candidateIDs: [first]).id == first)
    #expect(try registry.resolveSelection(explicitID: nil, candidateIDs: [first, first]).id == first)
    #expect(throws: PreviewRegistry.SelectionError.unknownExplicitIdentifier("missing")) {
        try registry.resolveSelection(explicitID: "missing", candidateIDs: [first])
    }
    #expect(throws: PreviewRegistry.SelectionError.unknownExplicitIdentifier(first)) {
        try registry.resolveSelection(explicitID: first, candidateIDs: [first])
    }
    #expect(throws: PreviewRegistry.SelectionError.noCandidate) {
        try registry.resolveSelection(explicitID: nil, candidateIDs: [])
    }
    #expect(throws: PreviewRegistry.SelectionError.ambiguous(derived.sorted())) {
        try registry.resolveSelection(explicitID: nil, candidateIDs: derived)
    }
    #expect(throws: PreviewRegistry.SelectionError.unknownCandidate("missing")) {
        try registry.resolveSelection(explicitID: nil, candidateIDs: [first, "missing"])
    }
    #expect(FixtureProbe.constructions == before)
    registry.removeAll()
    #expect(throws: PreviewRegistry.SelectionError.unknownExplicitIdentifier("named")) {
        try registry.resolveSelection(explicitID: "named", candidateIDs: [])
    }
}

/// Verifies filesystem identity without interpreting file IDs as paths.
@Test @MainActor
func associatesPreviewsWithCanonicalSourceFiles() throws {
    let manager = FileManager.default
    let temporary = manager.temporaryDirectory.appendingPathComponent("PreviewAssociation-\(UUID())", isDirectory: true)
    let root = temporary.appendingPathComponent("Package", isDirectory: true)
    let firstDirectory = root.appendingPathComponent("A", isDirectory: true)
    let secondDirectory = root.appendingPathComponent("B", isDirectory: true)
    try manager.createDirectory(at: firstDirectory, withIntermediateDirectories: true)
    defer {
        do {
            try manager.removeItem(at: temporary)
        } catch {
            Issue.record("Could not remove temporary fixture: \(error)")
        }
    }
    try manager.createDirectory(at: secondDirectory, withIntermediateDirectories: true)
    let firstFile = firstDirectory.appendingPathComponent("Screen.swift")
    let secondFile = secondDirectory.appendingPathComponent("Screen.swift")
    let outsideFile = temporary.appendingPathComponent("Outside.swift")
    let outsideDirectory = temporary.appendingPathComponent("Outside", isDirectory: true)
    let outsideChild = outsideDirectory.appendingPathComponent("Child", isDirectory: true)
    try manager.createDirectory(at: outsideChild, withIntermediateDirectories: true)
    try Data().write(to: firstFile)
    try Data().write(to: secondFile)
    try Data().write(to: outsideFile)
    try Data().write(to: outsideDirectory.appendingPathComponent("Screen.swift"))
    try Data().write(to: root.appendingPathComponent("Screen.swift"))
    try manager.createSymbolicLink(at: root.appendingPathComponent("Link"), withDestinationURL: firstDirectory)
    try manager.createSymbolicLink(at: root.appendingPathComponent("OutsideLink"), withDestinationURL: outsideFile)
    try manager.createSymbolicLink(at: root.appendingPathComponent("Escape"), withDestinationURL: outsideChild)

    let registry = PreviewRegistry()
    for (id, path) in [("a1", "A/Screen.swift"), ("a2", firstFile.path), ("b", secondFile.path)] {
        let descriptor = PreviewDescriptor(
            id: id,
            name: id,
            sourceLocation: .init(file: "Target/Screen.swift", line: 1, column: 1),
            factory: { AnyView(EmptyView()) }
        )
        try registry.register(descriptor, explicitID: nil, sourcePath: path)
    }

    let relative = try registry.descriptors(in: "A/./Screen.swift", packageRoot: root)
    #expect(Set(relative.map(\.id)) == ["a1", "a2"])
    let symlink = try registry.descriptors(in: "Link/Screen.swift", packageRoot: root)
    #expect(Set(symlink.map(\.id)) == ["a1", "a2"])
    #expect(try registry.descriptors(in: secondFile.path, packageRoot: root).map(\.id) == ["b"])
    #expect(throws: PreviewRegistry.FileAssociationError.sourceOutsidePackage("OutsideLink")) {
        try registry.descriptors(in: "OutsideLink", packageRoot: root)
    }
    #expect(throws: PreviewRegistry.FileAssociationError.parentTraversal("Escape/../Screen.swift")) {
        try registry.descriptors(in: "Escape/../Screen.swift", packageRoot: root)
    }
    #expect(throws: PreviewRegistry.FileAssociationError.invalidSourceFile("Target/Screen.swift")) {
        try registry.descriptors(in: "Target/Screen.swift", packageRoot: root)
    }
    let caseSensitivity = try root.resourceValues(forKeys: [.volumeSupportsCaseSensitiveNamesKey])
        .volumeSupportsCaseSensitiveNames
    let isCaseSensitive = try #require(caseSensitivity as Bool?)
    if isCaseSensitive {
        #expect(throws: PreviewRegistry.FileAssociationError.invalidSourceFile("A/SCREEN.SWIFT")) {
            try registry.descriptors(in: "A/SCREEN.SWIFT", packageRoot: root)
        }
    } else {
        let differentlyCased = try registry.descriptors(in: "A/SCREEN.SWIFT", packageRoot: root)
        #expect(Set(differentlyCased.map(\.id)) == ["a1", "a2"])
    }
    #if os(Windows)
    let alternateSeparators = try registry.descriptors(in: "A\\Screen.swift", packageRoot: root)
    #expect(Set(alternateSeparators.map(\.id)) == ["a1", "a2"])
    #endif

    let missingPath = PreviewRegistry()
    let missingDescriptor = PreviewDescriptor(
        id: "missing-path",
        name: "Missing",
        sourceLocation: .init(file: "Target/Screen.swift", line: 1, column: 1),
        factory: { AnyView(EmptyView()) }
    )
    try missingPath.register(missingDescriptor)
    #expect(throws: PreviewRegistry.FileAssociationError.missingSourcePath("missing-path")) {
        try missingPath.descriptors(in: firstFile.path, packageRoot: root)
    }

    let outside = PreviewRegistry()
    try outside.register(missingDescriptor, explicitID: nil, sourcePath: outsideFile.path)
    #expect(throws: PreviewRegistry.FileAssociationError.sourceOutsidePackage(outsideFile.path)) {
        try outside.descriptors(in: firstFile.path, packageRoot: root)
    }
}

/// Verifies that paths emitted by real macro expansions can be matched.
@Test @MainActor
func associatesGeneratedPreviewPaths() throws {
    let package = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
    let entries = fixtureRegistrations()
    let sourcePath = try #require(entries.first?.sourcePath)
    let matching = try fixtureRegistry().descriptors(in: sourcePath, packageRoot: package)
    #expect(Set(matching.map(\.id)) == Set(entries.map(\.descriptor.id)))
}
