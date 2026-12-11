import Foundation

extension EnvironmentValues {
    var platformSystem: PlatformSystemDefinition {
        get { self[PlatformSystemEntryKey.self] }
        set { self[PlatformSystemEntryKey.self] = newValue }
    }
}

private struct PlatformSystemEntryKey: EnvironmentKey {
    static var defaultValue: PlatformSystemDefinition { .none }
}
