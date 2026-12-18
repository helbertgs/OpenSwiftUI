import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Errors raised by the loopback connection.
enum PreviewConnectionError: Swift.Error, CustomStringConvertible {
    case connectFailed(String)
    case writeFailed(String)
    case closed

    var description: String {
        switch self {
        case .connectFailed(let reason): "Unable to connect to the preview controller: \(reason)"
        case .writeFailed(let reason): "Unable to write to the preview controller: \(reason)"
        case .closed: "The preview controller closed the connection."
        }
    }
}

/// A blocking, framed TCP connection to the controller on the loopback interface.
final class PreviewConnection {
    private let descriptor: Int32
    private var decoder = PreviewMessageDecoder()
    private var pending: [PreviewWireMessage] = []

    /// Connects to `127.0.0.1` on a port.
    init(port: Int) throws {
        let descriptor = socket(AF_INET, SOCK_STREAM, 0)
        guard descriptor >= 0 else {
            throw PreviewConnectionError.connectFailed(String(cString: strerror(errno)))
        }
        #if canImport(Darwin)
        var enabled: Int32 = 1
        setsockopt(descriptor, SOL_SOCKET, SO_NOSIGPIPE, &enabled, socklen_t(MemoryLayout<Int32>.size))
        #endif
        var address = sockaddr_in()
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = in_port_t(UInt16(truncatingIfNeeded: port)).bigEndian
        address.sin_addr.s_addr = in_addr_t(0x7F00_0001).bigEndian
        let result = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                connect(descriptor, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        guard result == 0 else {
            let reason = String(cString: strerror(errno))
            close(descriptor)
            throw PreviewConnectionError.connectFailed(reason)
        }
        self.descriptor = descriptor
    }

    deinit { close(descriptor) }

    /// Closes the connection, unblocking any pending read.
    func terminate() {
        _ = shutdown(descriptor, Int32(SHUT_RDWR))
    }

    /// Sends one message.
    func send(_ message: WireMessage, payload: Data = Data()) throws {
        var header = message
        header.payloadLength = payload.count
        let bytes = try PreviewMessageFraming.encode(header: header, payload: payload)
        try bytes.withUnsafeBytes { buffer in
            var offset = 0
            while offset < buffer.count {
                let written = write(descriptor, buffer.baseAddress! + offset, buffer.count - offset)
                if written < 0 {
                    if errno == EINTR { continue }
                    throw PreviewConnectionError.writeFailed(String(cString: strerror(errno)))
                }
                offset += written
            }
        }
    }

    /// Blocks until a message arrives; returns `nil` when the peer closed cleanly between messages.
    ///
    /// - Throws: A framing error for malformed input or a close in mid-message.
    func receive() throws -> (message: WireMessage, payload: Data)? {
        while pending.isEmpty {
            var buffer = [UInt8](repeating: 0, count: 64 * 1024)
            let count = read(descriptor, &buffer, buffer.count)
            if count < 0 {
                if errno == EINTR { continue }
                throw PreviewConnectionError.closed
            }
            if count == 0 {
                try decoder.finish()
                return nil
            }
            pending += try decoder.write(Data(buffer[0..<count]))
        }
        let next = pending.removeFirst()
        let message = try JSONDecoder().decode(WireMessage.self, from: next.header)
        return (message, next.payload)
    }
}
