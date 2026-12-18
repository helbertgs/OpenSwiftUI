import Foundation

/// Provides resources owned by the fixture's dependency.
public enum FixtureResources {
    /// The bundle containing the fixture image.
    public static var bundle: Bundle {
        .module
    }
}
