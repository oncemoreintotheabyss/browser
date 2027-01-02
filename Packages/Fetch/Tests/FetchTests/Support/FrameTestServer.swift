import CryptoKit
import Foundation
import Network

/// A WebSocket server that sends bytes a test wrote by hand right behind its handshake, in
/// one piece, so that they are all there before the client reads. It then ends the
/// connection, at once or when the client sends something: its Close frame.
final class FrameTestServer: Sendable {
  private let listener: NWListener
  private let queue = DispatchQueue(label: "Fetch.FrameTestServer")
  private let frames: [UInt8]
  private let endsAtOnce: Bool
  private let resets: Bool

  init(frames: [UInt8], endsAtOnce: Bool = false, resets: Bool = false) throws {
    self.frames = frames
    self.resets = resets
    self.endsAtOnce = endsAtOnce
    listener = try NWListener(using: .tcp, on: .any)
  }

  /// Starts listening; the port once it is ready.
  func start() async -> UInt16 {
    let (ports, found) = AsyncStream<UInt16>.makeStream()
    listener.stateUpdateHandler = { [listener] state in
      guard case .ready = state, let port = listener.port?.rawValue else { return }
      found.yield(port)
      found.finish()
    }
    listener.newConnectionHandler = { [self] connection in
      connection.start(queue: queue)
      shakeHands(on: connection, received: Data())
    }
    listener.start(queue: queue)
    return await ports.first { _ in true } ?? 0
  }

  func stop() {
    listener.cancel()
  }

  private func shakeHands(on connection: NWConnection, received: Data) {
    connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) {
      [self] data, _, _, error in
      guard error == nil, let data else { return connection.cancel() }
      let request = received + data
      guard request.suffix(4) == Data("\r\n\r\n".utf8) else {
        return shakeHands(on: connection, received: request)
      }
      let answer = Self.response(to: String(decoding: request, as: UTF8.self))
      connection.send(
        content: Data(answer.utf8) + frames,
        completion: .contentProcessed { [self] _ in end(connection) })
    }
  }

  private func end(_ connection: NWConnection) {
    if resets { return connection.forceCancel() }
    if endsAtOnce { return connection.cancel() }
    connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { _, _, _, _ in
      connection.cancel()
    }
  }

  /// https://www.rfc-editor.org/rfc/rfc6455#section-4.2.2
  private static func response(to request: String) -> String {
    let name = "sec-websocket-key:"
    let line = request.split(separator: "\r\n").first { $0.lowercased().hasPrefix(name) } ?? ""
    let key = line.dropFirst(name.count).trimmingCharacters(in: .whitespaces)
    let keyed = Data((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8)
    let accepted = Data(Insecure.SHA1.hash(data: keyed)).base64EncodedString()
    return [
      "HTTP/1.1 101 Switching Protocols", "Upgrade: websocket", "Connection: Upgrade",
      "Sec-WebSocket-Accept: \(accepted)", "", "",
    ].joined(separator: "\r\n")
  }
}
