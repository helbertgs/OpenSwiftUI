import Foundation
import Testing
@_spi(Preview) @testable import OpenSwiftUI

/// Counts how many times a preview's content was built.
@MainActor
private enum SectionProbe {
    static var builds = 0
}

#Preview("Section probe", id: "section-probe") {
    SectionProbe.recordBuild()
    return Text("probe")
}

#Preview {
    Text("unnamed probe")
}

#if DEBUG
#Preview("Debug probe", id: "section-debug-probe") {
    Text("debug")
}
#endif

#if OPENSWIFTUI_NEVER_DEFINED
#Preview("Excluded probe", id: "section-excluded-probe") {
    Text("excluded")
}
#endif

extension SectionProbe {
    /// Records that a preview's content was built.
    static func recordBuild() {
        builds += 1
    }
}

@MainActor
struct PreviewSectionTests {
    @Test func findsPreviewsDeclaredInLoadedBinariesWithoutBuildingThem() throws {
        let before = SectionProbe.builds
        let registrations = PreviewSection.registrations()
        let probe = try #require(registrations.first { $0.descriptor.id == "section-probe" })

        #expect(probe.explicitID == "section-probe")
        #expect(probe.descriptor.name == "Section probe")
        #expect(probe.descriptor.moduleName == "OpenSwiftUITests")
        #expect(probe.descriptor.sourceLocation.file == "OpenSwiftUITests/PreviewSectionTests.swift")
        #expect(URL(fileURLWithPath: probe.sourcePath).lastPathComponent == "PreviewSectionTests.swift")
        #expect(SectionProbe.builds == before)

        _ = probe.descriptor.makeView()
        #expect(SectionProbe.builds == before + 1)
    }

    @Test func derivesIdentifiersAndNamesWhenOmitted() throws {
        let unnamed = try #require(PreviewSection.registrations().first {
            $0.descriptor.sourceLocation.file.hasSuffix("PreviewSectionTests.swift") && $0.explicitID == nil
        })
        #expect(unnamed.descriptor.name.hasPrefix("Preview "))
        #expect(unnamed.descriptor.id.isEmpty == false)
    }

    @Test func honorsCompilationConditions() {
        let identifiers = Set(PreviewSection.registrations().map(\.descriptor.id))
        #if DEBUG
        #expect(identifiers.contains("section-debug-probe"))
        #endif
        #expect(identifiers.contains("section-excluded-probe") == false)
    }

    @Test func registrationsFeedTheRegistryWithoutDuplicates() throws {
        let registry = PreviewRegistry()
        for registration in PreviewSection.registrations().filter({ $0.descriptor.moduleName == "OpenSwiftUITests" }) {
            try registry.register(
                registration.descriptor, explicitID: registration.explicitID, sourcePath: registration.sourcePath
            )
        }
        #expect(registry.descriptor(for: "section-probe") != nil)
    }
}
