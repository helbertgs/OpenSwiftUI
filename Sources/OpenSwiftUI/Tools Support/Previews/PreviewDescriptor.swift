
import Foundation

/// Describes a preview that can be instantiated by the preview runtime.
@MainActor
public struct PreviewDescriptor: Identifiable {
    public typealias Factory = @MainActor () -> AnyView

    /// The preview's identifier, which must be unique within its registry.
    ///
    /// For `#Preview`, an explicit identifier is preserved. If omitted, the
    /// identifier is derived from the source location and can change when the
    /// declaration moves.
    public let id: String
    public let name: String
    /// The module containing the preview, or `nil` when it is unknown.
    ///
    /// This property supports generated preview registrations.
    @_spi(Preview) public let moduleName: String?
    public let sourceLocation: SourceLocation

    private let factory: Factory

    /// Creates a preview descriptor without module metadata.
    ///
    /// - Parameters:
    ///   - id: The preview's identifier.
    ///   - name: The preview's display name.
    ///   - sourceLocation: The location of the preview declaration.
    ///   - factory: A closure that creates the preview's root view.
    public init(
        id: String,
        name: String,
        sourceLocation: SourceLocation,
        factory: @escaping Factory
    ) {
        self.init(
            id: id,
            name: name,
            moduleName: nil,
            sourceLocation: sourceLocation,
            factory: factory
        )
    }

    /// Creates a preview descriptor with its originating module metadata.
    ///
    /// Use this initializer for generated preview registrations.
    ///
    /// - Parameters:
    ///   - id: The preview's identifier.
    ///   - name: The preview's display name.
    ///   - moduleName: The name of the originating module, or `nil` if unknown.
    ///   - sourceLocation: The location of the preview declaration.
    ///   - factory: A closure that creates the preview's root view.
    @_spi(Preview) public init(
        id: String,
        name: String,
        moduleName: String?,
        sourceLocation: SourceLocation,
        factory: @escaping Factory
    ) {
        self.id = id
        self.name = name
        self.moduleName = moduleName
        self.sourceLocation = sourceLocation
        self.factory = factory
    }

    /// Returns a descriptor identical to this one except for its module name.
    ///
    /// The returned descriptor shares this descriptor's factory and does not
    /// invoke it.
    ///
    /// - Parameter moduleName: The name of the originating module.
    @_spi(Preview) public func settingModuleName(_ moduleName: String?) -> PreviewDescriptor {
        PreviewDescriptor(
            id: id,
            name: name,
            moduleName: moduleName,
            sourceLocation: sourceLocation,
            factory: factory
        )
    }

    /// Creates a new instance of the preview's root view.
    public func makeView() -> AnyView {
        factory()
    }
}

/// Identifies the source location of a preview declaration.
public struct SourceLocation: Hashable, Sendable {
    public let file: String
    public let line: Int
    public let column: Int

    public init(
        file: String,
        line: Int,
        column: Int
    ) {
        self.file = file
        self.line = line
        self.column = column
    }
}
