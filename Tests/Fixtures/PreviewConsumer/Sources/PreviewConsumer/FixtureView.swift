import OpenSwiftUI
import PreviewFixtureData

/// A minimal view owned by a package consuming OpenSwiftUI.
struct FixtureView: View {
    /// Records construction so catalog discovery can be tested independently.
    @MainActor init(preview: String = "direct") {
        FixtureProbe.recordConstruction(preview)
    }

    /// The content to render in the fixture.
    var body: some View {
        Image("fixture", bundle: FixtureResources.bundle).frame(width: 4, height: 4)
    }
}

#Preview {
    FixtureView(preview: "first")
}

#Preview {
    FixtureView(preview: "second")
    FixtureView(preview: "second")
}

#Preview("Named", id: "named") {
    FixtureView(preview: "named")
}

#Preview(nil, id: nil) {
    FixtureView(preview: "unnamed")
}

#if DEBUG
#Preview("Debug", id: "debug") {
    FixtureView(preview: "debug")
}
#endif
