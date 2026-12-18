import Foundation

/// Stores and provides access to registered preview descriptors.
@MainActor
public final class PreviewRegistry {

    // MARK: - Error

    public enum RegistryError: Swift.Error, Equatable {
        case duplicateIdentifier(String)
        case invalidExplicitIdentifier(String)

        public static func == (a: Self, b: Self) -> Bool {
            switch (a, b) {
                case (.duplicateIdentifier(let lhs), .duplicateIdentifier(let rhs)):
                    return lhs == rhs
                case (.invalidExplicitIdentifier(let lhs), .invalidExplicitIdentifier(let rhs)):
                    return lhs == rhs
                default:
                    return false
            }
        }
    }

    /// An error encountered while restoring a preview selection.
    @_spi(Preview) public enum SelectionError: Swift.Error, Equatable {
        /// The explicit identifier is not registered as explicit.
        case unknownExplicitIdentifier(String)
        /// A candidate identifier is not registered.
        case unknownCandidate(String)
        /// No candidate was supplied.
        case noCandidate
        /// More than one distinct candidate was supplied.
        case ambiguous([String])
    }

    /// An error encountered while associating previews with a source file.
    @_spi(Preview) public enum FileAssociationError: Swift.Error, Equatable {
        /// The package root is not an existing directory.
        case invalidPackageRoot(String)
        /// The source file does not exist or is not a regular file.
        case invalidSourceFile(String)
        /// The source file resolves outside the package root.
        case sourceOutsidePackage(String)
        /// The source path contains a parent-directory component.
        case parentTraversal(String)
        /// A descriptor was registered without a filesystem path.
        case missingSourcePath(String)
    }

    // MARK: - Storage

    private var descriptors: [String: PreviewDescriptor] = [:]
    private var explicitIdentifiers: Set<String> = []
    private var sourcePaths: [String: String] = [:]

    // MARK: - Initialization

    public init() {}

    // MARK: - Registration

    public func register(
        _ descriptor: PreviewDescriptor
    ) throws {
        guard descriptors[descriptor.id] == nil else {
            throw RegistryError.duplicateIdentifier(descriptor.id)
        }

        descriptors[descriptor.id] = descriptor
    }

    /// Registers a descriptor and preserves its explicit identifier, if any.
    ///
    /// - Throws: A registry error if the identifier is inconsistent or already registered.
    @_spi(Preview) public func register(
        _ descriptor: PreviewDescriptor,
        explicitID: String?
    ) throws {
        if let explicitID, explicitID != descriptor.id {
            throw RegistryError.invalidExplicitIdentifier(explicitID)
        }
        try register(descriptor)
        if let explicitID {
            explicitIdentifiers.insert(explicitID)
        }
    }

    /// Registers a descriptor with its explicit ID and compiler source path.
    ///
    /// - Throws: A registry error if the identifier is inconsistent or already registered.
    @_spi(Preview) public func register(
        _ descriptor: PreviewDescriptor,
        explicitID: String?,
        sourcePath: String
    ) throws {
        try register(descriptor, explicitID: explicitID)
        sourcePaths[descriptor.id] = sourcePath
    }

    /// Registers all descriptors atomically.
    ///
    /// - Throws: ``RegistryError/duplicateIdentifier(_:)`` if an identifier
    ///   appears more than once or is already registered.
    public func register(
        contentsOf descriptors: [PreviewDescriptor]
    ) throws {
        var incomingIDs = Set<String>()
        for descriptor in descriptors {
            guard incomingIDs.insert(descriptor.id).inserted else {
                throw RegistryError.duplicateIdentifier(descriptor.id)
            }
        }

        for descriptor in descriptors {
            guard self.descriptors[descriptor.id] == nil else {
                throw RegistryError.duplicateIdentifier(descriptor.id)
            }
        }

        for descriptor in descriptors {
            self.descriptors[descriptor.id] = descriptor
        }
    }

    // MARK: - Lookup

    public func descriptor(
        for id: String
    ) -> PreviewDescriptor? {
        descriptors[id]
    }

    /// Restores a selection by explicit identifier or by unambiguous candidates.
    ///
    /// - Parameters:
    ///   - explicitID: The previously selected explicit identifier, if any.
    ///   - candidateIDs: Registered identifiers selected by the caller when no
    ///     explicit identifier is available.
    /// - Throws: A selection error if the identifier is missing or candidates
    ///   do not identify exactly one registered preview.
    @_spi(Preview) public func resolveSelection(
        explicitID: String?,
        candidateIDs: [String]
    ) throws -> PreviewDescriptor {
        if let explicitID {
            guard explicitIdentifiers.contains(explicitID),
                  let descriptor = descriptors[explicitID] else {
                throw SelectionError.unknownExplicitIdentifier(explicitID)
            }
            return descriptor
        }

        let identifiers = Array(Set(candidateIDs)).sorted()
        for id in identifiers where descriptors[id] == nil {
            throw SelectionError.unknownCandidate(id)
        }
        guard let id = identifiers.first else {
            throw SelectionError.noCandidate
        }
        guard identifiers.count == 1 else {
            throw SelectionError.ambiguous(identifiers)
        }
        guard let descriptor = descriptors[id] else {
            throw SelectionError.unknownCandidate(id)
        }
        return descriptor
    }

    /// Returns descriptors associated with a source file inside a package.
    ///
    /// Paths may be absolute or relative to the package root. Existing
    /// symlinks are resolved before checking containment and identity. Paths
    /// containing `..` are rejected.
    /// Generated files and other files outside the root are rejected.
    ///
    /// - Throws: A file association error if a path cannot be resolved.
    @_spi(Preview) public func descriptors(
        in sourcePath: String,
        packageRoot: URL
    ) throws -> [PreviewDescriptor] {
        guard packageRoot.isFileURL else {
            throw FileAssociationError.invalidPackageRoot(packageRoot.absoluteString)
        }
        let root = packageRoot.resolvingSymlinksInPath().standardizedFileURL
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: root.path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            throw FileAssociationError.invalidPackageRoot(root.path)
        }
        let rootDirectory = URL(fileURLWithPath: root.path, isDirectory: true)
        let requestedPath = try Self.canonicalSourcePath(sourcePath, relativeTo: rootDirectory)
        return try all.filter { descriptor in
            guard let registeredPath = sourcePaths[descriptor.id] else {
                throw FileAssociationError.missingSourcePath(descriptor.id)
            }
            return try Self.canonicalSourcePath(registeredPath, relativeTo: rootDirectory) == requestedPath
        }
    }

    /// Resolves an existing source file and checks that it remains in the package.
    private static func canonicalSourcePath(_ path: String, relativeTo root: URL) throws -> String {
        #if os(Windows)
        let components = path.split { $0 == "/" || $0 == "\\" }
        #else
        let components = path.split(separator: "/")
        #endif
        guard !components.contains("..") else {
            throw FileAssociationError.parentTraversal(path)
        }
        let resolved = URL(fileURLWithPath: path, relativeTo: root)
            .resolvingSymlinksInPath().standardizedFileURL
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: resolved.path, isDirectory: &isDirectory),
              !isDirectory.boolValue else {
            throw FileAssociationError.invalidSourceFile(path)
        }
        let resource = try resolved.resourceValues(forKeys: [.isRegularFileKey])
        guard resource.isRegularFile == true else {
            throw FileAssociationError.invalidSourceFile(path)
        }
        let rootComponents = root.pathComponents
        let sourceComponents = resolved.pathComponents
        guard sourceComponents.count > rootComponents.count,
              Array(sourceComponents.prefix(rootComponents.count)) == rootComponents else {
            throw FileAssociationError.sourceOutsidePackage(path)
        }
        return resolved.path
    }

    public var all: [PreviewDescriptor] {
        descriptors.values.sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    public var count: Int {
        descriptors.count
    }

    // MARK: - Removal

    public func removeAll() {
        descriptors.removeAll()
        explicitIdentifiers.removeAll()
        sourcePaths.removeAll()
    }
}
