import Foundation
import Testing
@testable import OpenSwiftUI

struct MessageFramingTests {
    @Test func fragmentedAndCoalescedMessagesPreservePayload() throws {
        let payload = Data([0, 255, 128, 10, 0, 1])
        let header = PreviewWireHeader(version: 1, type: "frame", sessionId: "session", payloadLength: payload.count)
        let empty = PreviewWireHeader(version: 1, type: "event", sessionId: "session", payloadLength: 0)
        let bytes = try PreviewMessageFraming.encode(header: header, payload: payload)
            + PreviewMessageFraming.encode(header: empty, payload: Data())
        for split in 0...bytes.count {
            var decoder = PreviewMessageDecoder()
            let first = try decoder.write(Data(bytes.prefix(split)))
            let second = try decoder.write(Data(bytes.dropFirst(split)))
            let messages = first + second
            try decoder.finish()
            #expect(messages.count == 2)
            #expect(messages.map(\.payload) == [payload, Data()])
            #expect(try messages.map { try PreviewMessageFraming.decodeHeader($0.header) } == [header, empty])
        }
    }

    @Test func truncatedAndInvalidMessagesFail() throws {
        let header = PreviewWireHeader(version: 1, type: "frame", sessionId: "s", payloadLength: 2)
        let bytes = try PreviewMessageFraming.encode(header: header, payload: Data([1, 2]))
        for length in 1..<bytes.count {
            var decoder = PreviewMessageDecoder()
            _ = try decoder.write(Data(bytes.prefix(length)))
            #expect(throws: PreviewWireError.incompleteMessage) {
                try decoder.finish()
            }
        }
        for prefix: [UInt8] in [[0, 0, 0, 0], [0, 1, 0, 1], [255, 255, 255, 255]] {
            var decoder = PreviewMessageDecoder()
            #expect(throws: PreviewWireError.invalidHeaderLength) {
                try decoder.write(Data(prefix))
            }
        }
        var malformed = PreviewMessageDecoder()
        #expect(throws: PreviewWireError.invalidHeader) {
            try malformed.write(Data([0, 0, 0, 1, 255]))
        }
        let oversized = PreviewWireHeader(
            version: 1, type: "frame", sessionId: "s",
            payloadLength: PreviewMessageFraming.maxPayloadBytes + 1
        )
        #expect(throws: PreviewWireError.invalidPayloadLength) {
            try PreviewMessageFraming.encode(header: oversized, payload: Data())
        }
        #expect(throws: PreviewWireError.invalidPayloadLength) {
            try PreviewMessageFraming.encode(header: header, payload: Data())
        }
    }

    @Test func decodesJavaScriptCompatibleHeaderWithAdditionalFields() throws {
        let json = Data(#"{"version":1,"type":"frame","sessionId":"session","payloadLength":3,"previewId":"p"}"#.utf8)
        var wire = Data([0, 0, 0, UInt8(json.count)])
        wire.append(json)
        wire.append(contentsOf: [255, 0, 128])
        var decoder = PreviewMessageDecoder()
        let message = try #require(decoder.write(wire).first)
        try decoder.finish()
        #expect(message.header == json)
        #expect(message.payload == Data([255, 0, 128]))
        #expect(try PreviewMessageFraming.decodeHeader(message.header).sessionId == "session")
    }
}
