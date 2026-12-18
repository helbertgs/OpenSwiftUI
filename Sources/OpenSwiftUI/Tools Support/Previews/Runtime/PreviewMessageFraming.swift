import Foundation

/// The required fields shared by all preview protocol message headers.
struct PreviewWireHeader: Codable, Equatable {
    /// The negotiated protocol version.
    let version: Int
    /// The message category.
    let type: String
    /// The identifier of the preview session.
    let sessionId: String
    /// The number of bytes following the JSON header.
    let payloadLength: Int
}

/// A decoded header and its unmodified binary payload.
struct PreviewWireMessage {
    /// The original UTF-8 JSON header, including unrecognized fields.
    let header: Data
    /// The original binary payload.
    let payload: Data
}

/// Errors raised for invalid or incomplete wire messages.
enum PreviewWireError: Swift.Error, Equatable {
    case invalidHeaderLength
    case invalidHeader
    case invalidPayloadLength
    case incompleteMessage
    case decoderFailed
}

/// Encodes and decodes the length-prefixed preview wire protocol.
enum PreviewMessageFraming {
    /// The maximum encoded header size, in bytes.
    static let maxHeaderBytes = 64 * 1024
    /// The maximum binary payload size, in bytes.
    static let maxPayloadBytes = 64 * 1024 * 1024

    /// Encodes a header and payload after validating their declared lengths.
    static func encode<Header: Encodable>(header: Header, payload: Data) throws -> Data {
        let json = try JSONEncoder().encode(header)
        guard !json.isEmpty, json.count <= maxHeaderBytes else {
            throw PreviewWireError.invalidHeaderLength
        }
        let required = try decodeHeader(json)
        guard required.payloadLength == payload.count else {
            throw PreviewWireError.invalidPayloadLength
        }
        let length = UInt32(json.count)
        var result = Data([
            UInt8(truncatingIfNeeded: length >> 24),
            UInt8(truncatingIfNeeded: length >> 16),
            UInt8(truncatingIfNeeded: length >> 8),
            UInt8(truncatingIfNeeded: length),
        ])
        result.append(json)
        result.append(payload)
        return result
    }

    /// Validates the mandatory fields while retaining unknown header fields.
    static func decodeHeader(_ data: Data) throws -> PreviewWireHeader {
        let header: PreviewWireHeader
        do {
            header = try JSONDecoder().decode(PreviewWireHeader.self, from: data)
        } catch {
            throw PreviewWireError.invalidHeader
        }
        guard header.version >= 0, header.version <= 9_007_199_254_740_991,
            !header.type.isEmpty, !header.sessionId.isEmpty
        else {
            throw PreviewWireError.invalidHeader
        }
        guard header.payloadLength >= 0, header.payloadLength <= maxPayloadBytes else {
            throw PreviewWireError.invalidPayloadLength
        }
        return header
    }
}

/// Incrementally decodes messages without assuming socket read boundaries.
struct PreviewMessageDecoder {
    private var prefix = Data()
    private var headerLength: Int?
    private var header = Data()
    private var payloadLength: Int?
    private var payload = Data()
    private var failed = false

    /// Consumes a chunk and returns all complete messages it contains.
    mutating func write(_ data: Data) throws -> [PreviewWireMessage] {
        guard !failed else {
            throw PreviewWireError.decoderFailed
        }
        do {
            return try decode(data)
        } catch {
            failed = true
            throw error
        }
    }

    /// Rejects a stream that ends before its current message is complete.
    func finish() throws {
        guard !failed, prefix.isEmpty, headerLength == nil else {
            throw PreviewWireError.incompleteMessage
        }
    }

    /// Decodes all complete messages from a chunk and retains incomplete data.
    private mutating func decode(_ data: Data) throws -> [PreviewWireMessage] {
        var messages: [PreviewWireMessage] = []
        var position = data.startIndex
        while position < data.endIndex {
            if headerLength == nil {
                let count = min(4 - prefix.count, data.distance(from: position, to: data.endIndex))
                let end = data.index(position, offsetBy: count)
                prefix.append(contentsOf: data[position..<end])
                position = end
                if prefix.count < 4 {
                    continue
                }
                let length = prefix.reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
                guard length > 0, length <= PreviewMessageFraming.maxHeaderBytes else {
                    throw PreviewWireError.invalidHeaderLength
                }
                headerLength = Int(length)
            }
            if let length = headerLength, payloadLength == nil {
                let count = min(length - header.count, data.distance(from: position, to: data.endIndex))
                let end = data.index(position, offsetBy: count)
                header.append(contentsOf: data[position..<end])
                position = end
                if header.count < length {
                    continue
                }
                payloadLength = try PreviewMessageFraming.decodeHeader(header).payloadLength
            }
            guard let length = payloadLength else {
                throw PreviewWireError.invalidHeader
            }
            let count = min(length - payload.count, data.distance(from: position, to: data.endIndex))
            let end = data.index(position, offsetBy: count)
            payload.append(contentsOf: data[position..<end])
            position = end
            if payload.count == length {
                messages.append(PreviewWireMessage(header: header, payload: payload))
                prefix = Data()
                headerLength = nil
                header = Data()
                payloadLength = nil
                payload = Data()
            }
        }
        return messages
    }
}
