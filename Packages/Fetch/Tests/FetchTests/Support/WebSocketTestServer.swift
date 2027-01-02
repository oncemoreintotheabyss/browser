import Foundation
import Network
import Synchronization

/// A WebSocket server on a loopback port, for the WebSocket channel tests. It accepts the
/// first subprotocol a client offers, answers with a `Set-Cookie` header, and echoes each
/// message back, except these texts: "close" makes it close with 4000 and "bye", and
/// "headers" sends back the request's `Cookie` and `Origin` header fields, one per line, and
/// "host" its `Host`.
/// A client offering the subprotocol "reject" is turned away. With `tls` options it speaks
/// `wss`.
final class WebSocketTestServer: Sendable {
  private let listener: NWListener
  private let queue = DispatchQueue(label: "Fetch.WebSocketTestServer")
  private let handshakes = HandshakeLog()

  init(tls: NWProtocolTLS.Options? = nil) throws {
    let options = NWProtocolWebSocket.Options()
    options.autoReplyPing = true
    options.setClientRequestHandler(queue) { [handshakes] subprotocols, headers in
      handshakes.record(headers)
      if subprotocols.contains("reject") {
        return NWProtocolWebSocket.Response(status: .reject, subprotocol: nil)
      }
      return NWProtocolWebSocket.Response(
        status: .accept, subprotocol: subprotocols.first,
        additionalHeaders: [(name: "Set-Cookie", value: "session=1")])
    }
    let parameters = tls.map { NWParameters(tls: $0) } ?? NWParameters.tcp
    parameters.defaultProtocolStack.applicationProtocols.insert(options, at: 0)
    listener = try NWListener(using: parameters, on: .any)
  }

  /// Starts listening; the port once it is ready.
  func start() async -> UInt16 {
    await withCheckedContinuation { continuation in
      let started = Mutex(false)
      listener.stateUpdateHandler = { [listener] state in
        guard case .ready = state, let port = listener.port?.rawValue else { return }
        let isFirst = started.withLock { isStarted in
          defer { isStarted = true }
          return !isStarted
        }
        if isFirst { continuation.resume(returning: port) }
      }
      listener.newConnectionHandler = { [self] connection in
        connection.start(queue: queue)
        receive(on: connection)
      }
      listener.start(queue: queue)
    }
  }

  func stop() {
    listener.cancel()
  }

  private func receive(on connection: NWConnection) {
    connection.receiveMessage { [self] content, context, _, error in
      guard error == nil, let metadata = Self.metadata(context) else { return }
      let bytes = content ?? Data()
      switch metadata.opcode {
      case .close:
        send(bytes, opcode: .close, closeCode: metadata.closeCode, on: connection)
        return
      case .text where bytes == Data("close".utf8):
        send(Data("bye".utf8), opcode: .close, closeCode: .applicationCode(4000), on: connection)
      case .text where bytes == Data("headers".utf8):
        send(Data(headerLines.utf8), opcode: .text, on: connection)
      case .text where bytes == Data("host".utf8):
        let host = handshakes.lastHeaders.first { $0.name.lowercased() == "host" }
        send(Data((host?.value ?? "").utf8), opcode: .text, on: connection)
      default:
        send(bytes, opcode: metadata.opcode, on: connection)
      }
      receive(on: connection)
    }
  }

  /// The `Origin` and `Cookie` header fields of the last handshake.
  private var headerLines: String {
    handshakes.lastHeaders
      .filter { ["origin", "cookie"].contains($0.name.lowercased()) }
      .map { "\($0.name.lowercased()): \($0.value)" }
      .sorted()
      .joined(separator: "\n")
  }

  private func send(
    _ bytes: Data,
    opcode: NWProtocolWebSocket.Opcode,
    closeCode: NWProtocolWebSocket.CloseCode? = nil,
    on connection: NWConnection
  ) {
    let metadata = NWProtocolWebSocket.Metadata(opcode: opcode)
    if let closeCode { metadata.closeCode = closeCode }
    let context = NWConnection.ContentContext(identifier: "message", metadata: [metadata])
    connection.send(
      content: bytes, contentContext: context, isComplete: true, completion: .idempotent)
  }

  private static func metadata(
    _ context: NWConnection.ContentContext?
  ) -> NWProtocolWebSocket.Metadata? {
    context?.protocolMetadata(definition: NWProtocolWebSocket.definition)
      as? NWProtocolWebSocket.Metadata
  }
}
