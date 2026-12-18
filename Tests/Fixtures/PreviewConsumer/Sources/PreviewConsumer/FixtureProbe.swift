import Foundation

/// Tracks fixture view construction during catalog discovery tests.
@MainActor
enum FixtureProbe {
    /// The number of views constructed by the fixture.
    static var constructions: Int { constructionLabels.count }

    /// The labels of the views constructed by the fixture.
    static var constructionLabels: [String] = []

    /// Records a fixture view construction.
    ///
    /// When `FIXTURE_PRINT` is set, the construction is also printed so tests
    /// can check that user output does not reach the preview channel.
    static func recordConstruction(_ label: String) {
        constructionLabels.append(label)
        if ProcessInfo.processInfo.environment["FIXTURE_PRINT"] != nil {
            print("fixture constructed \(label)")
        }
    }
}
