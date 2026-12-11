import Foundation

enum PlatformSystemDefinition: Equatable, Hashable, Sendable {
    case android
    case iOS
    case linux
    case macOS
    case none
    case uknown
    case windows
}

extension PlatformSystemDefinition {
    /// The platform the framework is currently running on.
    static var current: PlatformSystemDefinition {
        #if os(Windows)
            .windows
        #elseif os(macOS)
            .macOS
        #elseif os(iOS)
            .iOS
        #elseif os(Android)
            .android
        #elseif os(Linux)
            .linux
        #else
            .uknown
        #endif
    }
}
