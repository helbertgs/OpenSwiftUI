import Foundation

/// The entry point that connects a host process to its controller.
@_spi(Preview)
public enum PreviewRuntime {
    /// The environment variable the controller sets to ask a process to run as a preview host.
    public static let environmentKey = "OPENSWIFTUI_PREVIEW"

    /// Whether this process was started to serve previews instead of running normally.
    public static var isRequested: Bool {
        ProcessInfo.processInfo.environment[environmentKey] == "1"
    }

    /// Reads the session configuration from standard input, connects, and serves requests.
    ///
    /// The configuration is a single JSON line sent by the controller. The
    /// function returns after a `shutdown` request, and exits the process with
    /// a nonzero status for fatal connection or protocol errors. The previews
    /// served are the ones `#Preview` recorded in the process.
    @MainActor
    public static func run() {
        // Output from project code is a log stream; flush it per line so it appears while the host runs.
        setvbuf(stdout, nil, _IOLBF, 0)
        do {
            try serve(registrations: PreviewSection.registrations())
        } catch {
            FileHandle.standardError.write(Data("[OpenSwiftUI Preview] Runtime error: \(error)\n".utf8))
            exit(EXIT_FAILURE)
        }
    }

    @MainActor
    private static func serve(registrations: [_PreviewRegistration]) throws {
        guard let line = readLine(strippingNewline: true), let data = line.data(using: .utf8) else {
            throw RuntimeError.missingConfiguration
        }
        let configuration = try JSONDecoder().decode(PreviewSessionConfiguration.self, from: data)
        guard configuration.version == previewProtocolVersion else {
            throw RuntimeError.unsupportedVersion(configuration.version)
        }
        let session = try PreviewSession(configuration: configuration, registrations: registrations)
        let connection = try PreviewConnection(port: configuration.port)
        defer { connection.terminate() }

        try connection.send(session.hello())
        guard let welcome = try connection.receive(), welcome.message.type == "welcome" else {
            throw RuntimeError.rejected
        }

        while let (request, _) = try connection.receive() {
            let outcome = session.handle(request)
            for (message, payload) in outcome.messages {
                try connection.send(message, payload: payload)
            }
            if outcome.shouldStop { return }
        }
        throw PreviewConnectionError.closed
    }

    /// Errors raised while starting a session.
    enum RuntimeError: Swift.Error, CustomStringConvertible {
        case missingConfiguration
        case unsupportedVersion(Int)
        case rejected

        var description: String {
            switch self {
            case .missingConfiguration: "The session configuration was not provided on standard input."
            case .unsupportedVersion(let version): "Unsupported protocol version \(version)."
            case .rejected: "The controller rejected the connection."
            }
        }
    }
}
