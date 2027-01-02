import Foundation
import Network
import Synchronization
import WebURL

/// A WebSocket connection (RFC 6455) over Network.framework, which does the opening handshake
/// and the framing. A `ws` URL goes over TCP and a `wss` one over TLS.
/// https://websockets.spec.whatwg.org/#concept-websocket-establish
public final class WebSocketChannel: Sendable {
  private let connection: NWConnection
  /// Set once the connection has closed; later receives give the same close.
  private let finalEvent = Mutex<WebSocketChannelEvent?>(nil)

  /// The subprotocol the server chose, empty for none.
  public let selectedProtocol: String
  /// The extensions in use, always empty: Network.framework offers none.
  public let extensions = ""
  /// The header fields of the server's handshake response that Network.framework hands on.
  public let responseHeaders: HeaderList

  private init(connection: NWConnection) {
    self.connection = connection
    let metadata =
      connection.metadata(definition: NWProtocolWebSocket.definition)
      as? NWProtocolWebSocket.Metadata
    selectedProtocol = metadata?.selectedSubprotocol ?? ""
    responseHeaders = HeaderList(
      (metadata?.additionalServerHeaders ?? []).map { Header(name: $0.0, value: $0.1) })
  }

  /// Opens a connection to `url`, a `ws` or `wss` URL, offering `protocols` and sending
  /// `headers` with the handshake, directly. A server that refuses the handshake, or that is
  /// not reached within `timeout`, is a network error.
  public static func open(
    url: WebURL,
    protocols: [String],
    headers: HeaderList,
    timeout: Duration
  ) async throws(NetworkError) -> WebSocketChannel {
    try await open(
      url: url, protocols: protocols, headers: headers, timeout: timeout,
      route: .direct)
  }

  /// As above, along `route`, and with the TLS options of a `wss` connection: a test's own
  /// certificate authority. A proxy that cannot be used is a network error too; the
  /// connection is never made around it.
  static func open(
    url: WebURL,
    protocols: [String],
    headers: HeaderList,
    timeout: Duration,
    route: ProxyRoute = .direct,
    tls: NWProtocolTLS.Options = NWProtocolTLS.Options()
  ) async throws(NetworkError) -> WebSocketChannel {
    guard let endpointURL = URL(string: url.serialized(excludingFragment: true)) else {
      throw NetworkError(.other, "\(url.serialized) is not a URL Network.framework takes")
    }
    let options = NWProtocolWebSocket.Options()
    options.autoReplyPing = true
    options.setSubprotocols(protocols)
    options.setAdditionalHeaders(headers.map { (name: $0.name, value: $0.value) })
    let parameters = url.scheme == "wss" ? NWParameters(tls: tls) : NWParameters.tcp
    parameters.defaultProtocolStack.applicationProtocols.insert(options, at: 0)
    route.tunneled.configure(parameters)
    let connection = NWConnection(to: .url(endpointURL), using: parameters)
    let queue = DispatchQueue(label: "Fetch.WebSocketChannel")
    try await start(connection, on: queue, timeout: timeout)
    return WebSocketChannel(connection: connection)
  }

  private static func start(
    _ connection: NWConnection, on queue: DispatchQueue, timeout: Duration
  ) async throws(NetworkError) {
    let ready = OneShotResult<Void>()
    try await ready.wait(
      start: {
        connection.stateUpdateHandler = { state in
          switch state {
          case .ready: ready.deliver(.success(()))
          case .waiting(let error), .failed(let error):
            if ready.deliver(.failure(NetworkErrorMapping.map(error))) { connection.cancel() }
          case .cancelled:
            ready.deliver(.failure(NetworkError(.cancelled, "the connection was cancelled")))
          default: break
          }
        }
        connection.start(queue: queue)
        let seconds = Double(timeout.components.seconds)
        queue.asyncAfter(deadline: .now() + seconds) {
          let error = NetworkError(.timedOut, "no connection within \(Int(seconds)) seconds")
          if ready.deliver(.failure(error)) { connection.cancel() }
        }
      },
      onCancel: { connection.cancel() })
  }

  /// Sends `payload` as one message.
  public func send(_ payload: WebSocketPayload) async throws(NetworkError) {
    switch payload {
    case .text(let text): try await send(Data(text.utf8), opcode: .text)
    case .binary(let bytes): try await send(Data(bytes), opcode: .binary)
    }
  }

  private func send(
    _ content: Data, opcode: NWProtocolWebSocket.Opcode, closeCode: Int? = nil
  ) async throws(NetworkError) {
    let metadata = NWProtocolWebSocket.Metadata(opcode: opcode)
    if let closeCode, let code = try? NWProtocolWebSocket.CloseCode(rawValue: UInt16(closeCode)) {
      metadata.closeCode = code
    }
    let context = NWConnection.ContentContext(identifier: "message", metadata: [metadata])
    let sent = OneShotResult<Void>()
    try await sent.wait(
      start: {
        connection.send(
          content: content, contentContext: context, isComplete: true,
          completion: .contentProcessed { error in
            sent.deliver(error.map { .failure(NetworkErrorMapping.map($0)) } ?? .success(()))
          })
      },
      onCancel: { [connection] in connection.cancel() })
  }

  /// Starts the closing handshake with `code` (none sends no status code) and `reason`;
  /// `receive()` gives the close once the server answers.
  public func close(code: Int?, reason: String) async {
    try? await send(Data(reason.utf8), opcode: .close, closeCode: code ?? 1005)
  }

  /// The next message, or the close once the connection has closed.
  public func receive() async -> WebSocketChannelEvent {
    if let finalEvent = finalEvent.withLock({ $0 }) { return finalEvent }
    let received = OneShotResult<WebSocketChannelEvent>()
    let event = try? await received.wait(
      start: {
        connection.receiveMessage { content, context, _, error in
          received.deliver(.success(Self.event(content, context, error)))
        }
      },
      onCancel: { [connection] in connection.cancel() })
    return finish(with: event ?? .closed(code: 1006, reason: "", wasClean: false))
  }

  /// Keeps a close for later receives, and lets the connection go.
  private func finish(with event: WebSocketChannelEvent) -> WebSocketChannelEvent {
    guard case .closed = event else { return event }
    finalEvent.withLock { $0 = event }
    connection.cancel()
    return event
  }

  private static func event(
    _ content: Data?, _ context: NWConnection.ContentContext?, _ error: NWError?
  ) -> WebSocketChannelEvent {
    let bytes = Array(content ?? Data())
    // A server that closes the TCP connection right after its Close frame gets the frame here
    // with the error that followed it, so a Close frame or a message counts even with an error.
    guard
      let metadata = context?.protocolMetadata(definition: NWProtocolWebSocket.definition)
        as? NWProtocolWebSocket.Metadata,
      error == nil || content != nil || metadata.opcode == .close
    else { return .closed(code: 1006, reason: "", wasClean: false) }
    switch metadata.opcode {
    case .text: return .message(.text(String(decoding: bytes, as: UTF8.self)))
    case .binary: return .message(.binary(bytes))
    case .close:
      let reason = String(decoding: bytes, as: UTF8.self)
      return .closed(code: number(metadata.closeCode), reason: reason, wasClean: true)
    case .cont, .ping, .pong: return .closed(code: 1006, reason: "", wasClean: false)
    @unknown default: return .closed(code: 1006, reason: "", wasClean: false)
    }
  }

  private static func number(_ code: NWProtocolWebSocket.CloseCode) -> Int {
    switch code {
    case .protocolCode(let defined): Int(defined.rawValue)
    case .applicationCode(let value), .privateCode(let value): Int(value)
    @unknown default: 1005
    }
  }
}
