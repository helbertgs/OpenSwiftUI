import Foundation


/// Serves protocol requests for one session on the main actor.
@MainActor
final class PreviewSession {
    private let configuration: PreviewSessionConfiguration
    private let registry: PreviewRegistry
    private var selection: (descriptor: PreviewDescriptor, width: Double?, height: Double?, scale: Double)?
    private var nextSequence: UInt64 = 1

    /// Registered features this runtime advertises in `hello`.
    static let capabilities = ["initialize", "listPreviews", "selectPreview", "render", "ping", "shutdown"]

    /// Creates a session and registers the previews it serves.
    ///
    /// - Parameter registrations: The previews found in the process.
    /// - Throws: A registry error if two previews share an identifier.
    init(configuration: PreviewSessionConfiguration, registrations: [_PreviewRegistration]) throws {
        self.configuration = configuration
        registry = PreviewRegistry()
        for registration in registrations {
            try registry.register(
                registration.descriptor,
                explicitID: registration.explicitID,
                sourcePath: registration.sourcePath
            )
        }
    }

    /// Whether a handled request asks the runtime to stop.
    struct Outcome {
        var messages: [(WireMessage, Data)] = []
        var shouldStop = false
    }

    /// Handles one request and returns the messages to send, in order.
    func handle(_ request: WireMessage) -> Outcome {
        guard request.type == "request", let requestId = request.requestId, let command = request.command else {
            return Outcome(messages: [(failure(request.requestId, "invalidRequest", "The message is not a request."), Data())])
        }
        switch command {
        case "initialize", "ping":
            var response = success(requestId)
            response.runtimeVersion = "1"
            response.generation = configuration.generation
            return Outcome(messages: [(response, Data())])
        case "listPreviews":
            return listPreviews(request, requestId)
        case "selectPreview":
            return selectPreview(request, requestId)
        case "render":
            return render(requestId)
        case "shutdown":
            return Outcome(messages: [(success(requestId), Data())], shouldStop: true)
        default:
            return Outcome(messages: [(failure(requestId, "unknownCommand", "Unknown command: \(command)"), Data())])
        }
    }

    private func listPreviews(_ request: WireMessage, _ requestId: String) -> Outcome {
        let descriptors: [PreviewDescriptor]
        do {
            if let file = request.file {
                descriptors = try registry.descriptors(
                    in: file, packageRoot: URL(fileURLWithPath: configuration.packageRoot, isDirectory: true)
                )
            } else {
                descriptors = registry.all
            }
        } catch {
            return Outcome(messages: [(failure(requestId, "invalidFile", "\(error)"), Data())])
        }
        var response = success(requestId)
        response.previews = descriptors
            .sorted { ($0.sourceLocation.file, $0.sourceLocation.line, $0.sourceLocation.column)
                < ($1.sourceLocation.file, $1.sourceLocation.line, $1.sourceLocation.column) }
            .map {
                WirePreview(
                    id: $0.id, name: $0.name, module: $0.moduleName, file: $0.sourceLocation.file,
                    line: $0.sourceLocation.line, column: $0.sourceLocation.column
                )
            }
        return Outcome(messages: [(response, Data())])
    }

    private func selectPreview(_ request: WireMessage, _ requestId: String) -> Outcome {
        guard let id = request.previewId else {
            return Outcome(messages: [(failure(requestId, "invalidRequest", "previewId is required."), Data())])
        }
        guard let descriptor = registry.descriptor(for: id) else {
            return Outcome(messages: [(failure(requestId, "previewNotFound", "No preview has identifier \(id)."), Data())])
        }
        let scale = request.scale ?? 1
        guard scale.isFinite, scale > 0, (request.width ?? 1) > 0, (request.height ?? 1) > 0 else {
            return Outcome(messages: [(failure(requestId, "invalidSize", "Size and scale must be positive."), Data())])
        }
        selection = (descriptor, request.width, request.height, scale)
        var response = success(requestId)
        response.previewId = id
        return Outcome(messages: [(response, Data())])
    }

    /// Accepts a render request, then renders only the selected preview's factory.
    private func render(_ requestId: String) -> Outcome {
        guard let selection else {
            return Outcome(messages: [(failure(requestId, "noSelection", "Select a preview before rendering."), Data())])
        }
        var messages: [(WireMessage, Data)] = [(success(requestId), Data())]
        do {
            let renderer = ImageRenderer(content: selection.descriptor.makeView())
            renderer.scale = selection.scale
            renderer.proposedSize = ProposedViewSize(width: selection.width, height: selection.height)
            let sequence = nextSequence
            nextSequence += 1
            let frame = try renderer.renderPreviewFrame(generation: configuration.generation, sequence: sequence)
            var header = envelope("frame")
            header.requestId = requestId
            header.previewId = selection.descriptor.id
            header.generation = frame.generation
            header.sequence = frame.sequence
            header.pixelWidth = frame.width
            header.pixelHeight = frame.height
            header.bytesPerRow = frame.bytesPerRow
            header.pointWidth = frame.pointWidth
            header.pointHeight = frame.pointHeight
            header.scale = frame.scale
            header.pixelFormat = frame.pixelFormat.rawValue
            header.colorSpace = frame.colorSpace.rawValue
            header.orientation = frame.orientation.rawValue
            header.alphaMode = frame.alphaMode.rawValue
            messages.append((header, Data(frame.pixels)))
        } catch {
            var event = envelope("error")
            event.requestId = requestId
            event.previewId = selection.descriptor.id
            event.error = WireError(code: "renderFailed", message: "\(error)")
            messages.append((event, Data()))
        }
        return Outcome(messages: messages)
    }

    /// Creates the first message sent after connecting.
    func hello() -> WireMessage {
        var message = envelope("hello")
        message.token = configuration.token
        message.capabilities = Self.capabilities
        return message
    }

    private func envelope(_ type: String) -> WireMessage {
        WireMessage(type: type, sessionId: configuration.sessionId)
    }

    private func success(_ requestId: String) -> WireMessage {
        var message = envelope("response")
        message.requestId = requestId
        message.ok = true
        return message
    }

    private func failure(_ requestId: String?, _ code: String, _ text: String) -> WireMessage {
        var message = envelope("response")
        message.requestId = requestId
        message.ok = false
        message.error = WireError(code: code, message: text)
        return message
    }
}
