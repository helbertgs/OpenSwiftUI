import Foundation
import Testing
@_spi(Preview) @testable import OpenSwiftUI


@MainActor
struct PreviewHostSessionTests {
    private let configuration = PreviewSessionConfiguration(
        version: 1, port: 0, token: "t", sessionId: "s", generation: 5,
        packageRoot: FileManager.default.temporaryDirectory.path
    )

    private func makeSession(factoryCalls: FactoryCounter = FactoryCounter()) throws -> PreviewSession {
        let descriptor = PreviewDescriptor(
            id: "red", name: "Red", moduleName: "M",
            sourceLocation: .init(file: "M/V.swift", line: 3, column: 1)
        ) {
            factoryCalls.count += 1
            return AnyView(Color.red.frame(width: 2, height: 2))
        }
        let registration = _PreviewRegistration(
            descriptor: descriptor, explicitID: "red", sourcePath: "/nonexistent/V.swift"
        )
        return try PreviewSession(configuration: configuration, registrations: [registration])
    }

    private func request(_ command: String, _ id: String = "r", configure: (inout WireMessage) -> Void = { _ in }) -> WireMessage {
        var message = WireMessage(type: "request", sessionId: "s")
        message.requestId = id
        message.command = command
        configure(&message)
        return message
    }

    @Test func listingDoesNotConstructViewsAndRepeatsTheRequestIdentifier() throws {
        let box = FactoryCounter()
        let session = try makeSession(factoryCalls: box)
        let outcome = session.handle(request("listPreviews", "list-1"))
        let response = try #require(outcome.messages.first?.0)
        #expect(outcome.messages.count == 1)
        #expect(response.requestId == "list-1" && response.ok == true)
        #expect(response.previews == [WirePreview(id: "red", name: "Red", module: "M", file: "M/V.swift", line: 3, column: 1)])
        #expect(box.count == 0)
    }

    @Test func unknownAndMalformedRequestsAreRecoverable() throws {
        let session = try makeSession()
        let unknown = session.handle(request("mystery"))
        #expect(unknown.messages.first?.0.error?.code == "unknownCommand")
        #expect(unknown.shouldStop == false)
        let malformed = session.handle(WireMessage(type: "response", sessionId: "s"))
        #expect(malformed.messages.first?.0.error?.code == "invalidRequest")
        #expect(session.handle(request("ping")).messages.first?.0.ok == true)
    }

    @Test func selectionValidatesIdentifierAndSize() throws {
        let session = try makeSession()
        let missing = session.handle(request("selectPreview") { $0.previewId = "none" })
        #expect(missing.messages.first?.0.error?.code == "previewNotFound")
        let invalid = session.handle(request("selectPreview") { $0.previewId = "red"; $0.scale = 0 })
        #expect(invalid.messages.first?.0.error?.code == "invalidSize")
        let none = session.handle(request("render"))
        #expect(none.messages.count == 1)
        #expect(none.messages.first?.0.error?.code == "noSelection")
    }

    @Test func renderAcceptsThenSendsOneCorrelatedFrameWithRawPixels() throws {
        let box = FactoryCounter()
        let session = try makeSession(factoryCalls: box)
        _ = session.handle(request("selectPreview") { $0.previewId = "red"; $0.scale = 2 })
        #expect(box.count == 0)
        let outcome = session.handle(request("render", "render-9"))
        #expect(outcome.messages.count == 2)
        let (accepted, _) = outcome.messages[0]
        let (frame, pixels) = outcome.messages[1]
        #expect(accepted.type == "response" && accepted.requestId == "render-9" && accepted.ok == true)
        #expect(frame.type == "frame" && frame.requestId == "render-9" && frame.previewId == "red")
        #expect(frame.generation == 5 && frame.sequence == 1)
        #expect(frame.pixelWidth == 4 && frame.pixelHeight == 4 && frame.bytesPerRow == 16)
        #expect(frame.scale == 2 && frame.pointWidth == 2 && frame.pointHeight == 2)
        #expect([frame.pixelFormat, frame.colorSpace, frame.orientation, frame.alphaMode] == ["rgba8", "sRGB", "topLeft", "premultiplied"])
        #expect(pixels.count == 4 * 4 * 4)
        let first = Array(pixels.prefix(4))
        #expect(first[3] == 255 && first[0] > first[1] && first[0] > first[2])
        #expect(box.count == 1)
        let second = session.handle(request("render"))
        #expect(second.messages[1].0.sequence == 2)
    }

    @Test func shutdownRespondsAndStops() throws {
        let outcome = try makeSession().handle(request("shutdown", "bye"))
        #expect(outcome.messages.first?.0.requestId == "bye")
        #expect(outcome.shouldStop)
    }

    @Test func duplicateIdentifiersFailBeforeAnyViewIsBuilt() {
        let registrations = [1, 2].map { line in
            _PreviewRegistration(
                descriptor: PreviewDescriptor(
                    id: "dup", name: "Dup", sourceLocation: .init(file: "M/V.swift", line: line, column: 1)
                ) { AnyView(EmptyView()) },
                explicitID: nil,
                sourcePath: "/nonexistent/V.swift"
            )
        }
        #expect(throws: PreviewRegistry.RegistryError.duplicateIdentifier("dup")) {
            try PreviewSession(configuration: configuration, registrations: registrations)
        }
    }
}

/// A reference counter shared with preview factories.
@MainActor final class FactoryCounter {
    var count = 0
}
