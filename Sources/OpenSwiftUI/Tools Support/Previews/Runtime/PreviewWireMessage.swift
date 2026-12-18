import Foundation

/// The protocol version implemented by this runtime.
let previewProtocolVersion = 1

/// A structured error carried by a response or an error event.
struct WireError: Codable, Equatable {
    /// A stable, machine-readable error code.
    let code: String
    /// A human-readable explanation.
    let message: String
}

/// Metadata describing one preview in the catalog.
struct WirePreview: Codable, Equatable {
    let id: String
    let name: String
    let module: String?
    let file: String
    let line: Int
    let column: Int
}

/// The JSON header of every protocol message.
///
/// Fields not used by a message type are omitted. Unknown fields sent by a peer
/// are ignored.
struct WireMessage: Codable, Equatable {
    var version: Int = previewProtocolVersion
    var type: String
    var sessionId: String
    var payloadLength: Int = 0

    var requestId: String?
    var command: String?
    var ok: Bool?
    var error: WireError?

    var token: String?
    var capabilities: [String]?
    var runtimeVersion: String?

    var file: String?
    var previewId: String?
    var width: Double?
    var height: Double?
    var scale: Double?
    var previews: [WirePreview]?

    var generation: UInt64?
    var sequence: UInt64?
    var pixelWidth: Int?
    var pixelHeight: Int?
    var bytesPerRow: Int?
    var pointWidth: Double?
    var pointHeight: Double?
    var pixelFormat: String?
    var colorSpace: String?
    var orientation: String?
    var alphaMode: String?
}

/// The session configuration the controller sends to the host's standard input.
struct PreviewSessionConfiguration: Codable, Equatable, Sendable {
    /// The protocol version the controller speaks.
    let version: Int
    /// The loopback port the controller is listening on.
    let port: Int
    /// The secret that authenticates this host to the controller.
    let token: String
    /// The session identifier repeated in every message.
    let sessionId: String
    /// The build generation this host was started for.
    let generation: UInt64
    /// The Swift package root, used to resolve source files.
    let packageRoot: String
}
