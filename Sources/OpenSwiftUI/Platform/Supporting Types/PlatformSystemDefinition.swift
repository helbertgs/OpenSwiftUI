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
        return .windows
        #elseif os(macOS)
        return .macOS
        #elseif os(iOS)
        return .iOS
        #elseif os(Android)
        return .android
        #elseif os(Linux)
        return .linux
        #else
        return .uknown
        #endif
    }
}