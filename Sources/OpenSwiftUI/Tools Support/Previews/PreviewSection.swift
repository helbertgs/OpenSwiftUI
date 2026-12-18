import Foundation
#if canImport(Darwin)
import MachO
#endif

/// A preview declaration recorded by `#Preview` in the binary that contains it.
///
/// This type supports macro expansions and the preview runtime. It is not
/// intended for use in app code.
@_documentation(visibility: internal)
@MainActor
public struct _PreviewRegistration {
    /// The descriptor of the preview.
    @_spi(Preview) public let descriptor: PreviewDescriptor
    /// The identifier written by the developer, or `nil` when it was derived from the source position.
    @_spi(Preview) public let explicitID: String?
    /// The compiler-reported file path of the declaration.
    @_spi(Preview) public let sourcePath: String

    /// Creates a registration.
    ///
    /// - Parameters:
    ///   - descriptor: The descriptor of the preview.
    ///   - explicitID: The identifier written by the developer, if any.
    ///   - sourcePath: The compiler-reported file path of the declaration.
    public init(descriptor: PreviewDescriptor, explicitID: String?, sourcePath: String) {
        self.descriptor = descriptor
        self.explicitID = explicitID
        self.sourcePath = sourcePath
    }
}

/// Finds the previews that `#Preview` recorded in the loaded binaries.
///
/// Each `#Preview` stores a pointer to a function in a dedicated section of its
/// binary. Reading the section creates descriptors without invoking any
/// preview's view factory. Only Mach-O platforms are supported at the moment;
/// other platforms report no previews.
@_spi(Preview)
@MainActor
public enum PreviewSection {
    /// The section, within `__DATA`, that `#Preview` writes to.
    static let machOSectionName = "__ospreviews"

    /// A function that writes one ``_PreviewRegistration`` to the memory it receives.
    private typealias Entry = @convention(c) (UnsafeMutableRawPointer) -> Void

    /// Returns the registrations of every loaded image, with their module names set.
    ///
    /// The order of registrations is not defined.
    public static func registrations() -> [_PreviewRegistration] {
        #if canImport(Darwin)
        var result: [_PreviewRegistration] = []
        for index in 0..<_dyld_image_count() {
            guard let header = _dyld_get_image_header(index) else { continue }
            var size: UInt = 0
            guard let base = getsectiondata(
                UnsafeRawPointer(header).assumingMemoryBound(to: mach_header_64.self),
                "__DATA", machOSectionName, &size
            ) else { continue }
            let entries = UnsafeBufferPointer(
                start: UnsafeRawPointer(base).assumingMemoryBound(to: Entry.self),
                count: Int(size) / MemoryLayout<Entry>.stride
            )
            for entry in entries {
                let slot = UnsafeMutablePointer<_PreviewRegistration>.allocate(capacity: 1)
                defer { slot.deallocate() }
                entry(slot)
                let registration = slot.move()
                // A `#fileID` starts with the name of the module that contains the declaration.
                let module = registration.descriptor.sourceLocation.file.split(separator: "/").first.map(String.init)
                result.append(_PreviewRegistration(
                    descriptor: registration.descriptor.settingModuleName(module),
                    explicitID: registration.explicitID,
                    sourcePath: registration.sourcePath
                ))
            }
        }
        return result
        #else
        return []
        #endif
    }
}
