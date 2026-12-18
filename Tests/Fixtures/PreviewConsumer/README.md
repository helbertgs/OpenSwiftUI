# Preview consumer fixture

This Swift package uses OpenSwiftUI as a local dependency from outside the
OpenSwiftUI module, the way an app's library target would. From the
repository root, with Swift 6.4 or later:

```sh
swift build --package-path Tests/Fixtures/PreviewConsumer
swift test --package-path Tests/Fixtures/PreviewConsumer
```

The fixture's view uses an image resource supplied by a separate local target.
`FixtureView.swift` declares several `#Preview`s (named, unnamed, with an
explicit `id`, with several views, and one inside `#if DEBUG`). Each `#Preview`
records itself in a section of the binary that contains it, and
`PreviewSection.registrations()` reads those records without building any view.
No plugin, catalog, or `Package.swift` change is needed.

The tests check discovery without constructing views, identifiers and names,
duplicate detection, file association, and offscreen rendering from an external
module. The end-to-end flow, with a generated host process, is covered by
`Extension/vscode-openswiftui-preview/test/e2e-fixture.test.js`.

Previews recorded for the fixture have `PreviewConsumer` as their module, and
their file is a `#fileID`, not a filesystem path; the compiler-reported path is
kept separately for file association.
