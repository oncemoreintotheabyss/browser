import Foundation
import Network
import Synchronization

/// A WebSocket server on this Mac. It echoes each message, except "headers", which it answers
/// with the handshake's `Cookie` and `Origin` header fields, one per line, and "close", which
/// makes it close with 4000 and "bye". It keeps the code of each close a client sends.
final class WebSocketServer: Sendable {
  private struct Record {
    var headers: [(name: String, value: String)] = []
    var handshakes = 0
    var closeCodes: [Int] = []
  }

  private let listener: NWListener
  private let queue = DispatchQueue(label: "WebSocketServer")
  private let record: RecordBox

  private final class RecordBox: Sendable {
    let value = Mutex(Record())
  }

  init() throws {
    let record = RecordBox()
    self.record = record
    let options = NWProtocolWebSocket.Options()
    options.setClientRequestHandler(queue) { subprotocols, headers in
      record.value.withLock {
        $0.headers = headers
        $0.handshakes += 1
      }
      return NWProtocolWebSocket.Response(status: .accept, subprotocol: subprotocols.first)
    }
    let parameters = NWParameters.tcp
    parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
    parameters.defaultProtocolStack.applicationProtocols.insert(options, at: 0)
    listener = try NWListener(using: parameters)
  }

  var handshakes: Int { record.value.withLock { $0.handshakes } }
  var closeCodes: [Int] { record.value.withLock { $0.closeCodes } }

  /// Starts listening; the address once it is ready.
  func start() async -> String {
    let port = await withCheckedContinuation { (continuation: CheckedContinuation<UInt16, Never>) in
      listener.stateUpdateHandler = { [listener] state in
        guard case .ready = state else { return }
        listener.stateUpdateHandler = nil
        continuation.resume(returning: listener.port?.rawValue ?? 0)
      }
      listener.newConnectionHandler = { [self] connection in
        connection.start(queue: queue)
        receive(on: connection)
      }
      listener.start(queue: queue)
    }
    return "ws://127.0.0.1:\(port)/"
  }

  func stop() { listener.cancel() }

  private func receive(on connection: NWConnection) {
    connection.receiveMessage { [self] content, context, _, error in
      guard error == nil,
        let metadata = context?.protocolMetadata(definition: NWProtocolWebSocket.definition)
          as? NWProtocolWebSocket.Metadata
      else { return }
      let bytes = content ?? Data()
      switch metadata.opcode {
      case .close:
        record.value.withLock { $0.closeCodes.append(Self.number(metadata.closeCode)) }
        return send(bytes, .close, metadata.closeCode, on: connection)
      case .text where bytes == Data("close".utf8):
        send(Data("bye".utf8), .close, .applicationCode(4000), on: connection)
      case .text where bytes == Data("headers".utf8):
        send(Data(headerLines.utf8), .text, on: connection)
      default: send(bytes, metadata.opcode, on: connection)
      }
      receive(on: connection)
    }
  }

  private var headerLines: String {
    record.value.withLock { $0.headers }
      .filter { ["origin", "cookie"].contains($0.name.lowercased()) }
      .map { "\($0.name.lowercased()): \($0.value)" }
      .sorted()
      .joined(separator: "\n")
  }

  private func send(
    _ bytes: Data, _ opcode: NWProtocolWebSocket.Opcode,
    _ closeCode: NWProtocolWebSocket.CloseCode? = nil, on connection: NWConnection
  ) {
    let metadata = NWProtocolWebSocket.Metadata(opcode: opcode)
    if let closeCode { metadata.closeCode = closeCode }
    let context = NWConnection.ContentContext(identifier: "message", metadata: [metadata])
    connection.send(
      content: bytes, contentContext: context, isComplete: true, completion: .idempotent)
  }

  private static func number(_ code: NWProtocolWebSocket.CloseCode) -> Int {
    switch code {
    case .protocolCode(let defined): Int(defined.rawValue)
    case .applicationCode(let value), .privateCode(let value): Int(value)
    @unknown default: 0
    }
  }
}
