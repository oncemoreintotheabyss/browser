import Foundation
import Network
import Synchronization

/// A QUIC connection on Network.framework as an `HTTP3Session`: an `NWConnectionGroup` over a
/// multiplex group, with ALPN `h3`. Streams are its connections: extracted to open one, handed
/// over by `newConnectionHandler` when the server opens one. Only `NetworkFrameworkQUIC*`, the
/// glue to Network.framework, is not exercised by the tests.
final class NetworkFrameworkQUICSession: HTTP3Session {
  private struct Incoming {
    var streams: [any HTTP3Stream] = []
    var waiter: CheckedContinuation<(any HTTP3Stream)?, Never>?
    var isEnded = false
  }

  private let group: NWConnectionGroup
  private let queue = DispatchQueue(label: "Fetch.NetworkFrameworkQUICSession")
  private let incoming = Mutex(Incoming())

  private init(group: NWConnectionGroup) {
    self.group = group
  }

  /// A QUIC connection to the endpoint's host at `port`, once it is ready.
  static func connect(to endpoint: HTTP1Endpoint, port: UInt16, timeout: Duration)
    async throws(NetworkError)
    -> NetworkFrameworkQUICSession
  {
    guard let port = NWEndpoint.Port(rawValue: port) else {
      throw NetworkError(.blocked, "port \(port) is not usable")
    }
    let options = NWProtocolQUIC.Options(alpn: ["h3"])
    options.idleTimeout = 30_000
    let host = NWEndpoint.Host(NetworkFrameworkTransport.endpointHost(endpoint.host))
    let group = NWConnectionGroup(
      with: NWMultiplexGroup(to: .hostPort(host: host, port: port)),
      using: NWParameters(quic: options))
    let session = NetworkFrameworkQUICSession(group: group)
    try await session.start(timeout: timeout)
    return session
  }

  private func start(timeout: Duration) async throws(NetworkError) {
    let ready = OneShotResult<Void>()
    group.newConnectionHandler = { [weak self] connection in self?.accept(connection) }
    try await ready.wait(
      start: {
        group.stateUpdateHandler = { [weak self] state in
          switch state {
          case .ready: ready.deliver(.success(()))
          case .failed(let error):
            ready.deliver(.failure(NetworkErrorMapping.map(error)))
            self?.endIncoming()
          case .cancelled:
            ready.deliver(.failure(NetworkError(.cancelled, "the QUIC connection was cancelled")))
            self?.endIncoming()
          default: break
          }
        }
        group.start(queue: queue)
        queue.asyncAfter(deadline: .now() + Double(timeout.components.seconds)) { [group] in
          if ready.deliver(.failure(NetworkError(.timedOut, "no QUIC connection"))) {
            group.cancel()
          }
        }
      },
      onCancel: { [group] in group.cancel() })
  }

  func openBidirectionalStream() async throws(NetworkError) -> any HTTP3Stream {
    try await openStream(direction: .bidirectional)
  }

  func openUnidirectionalStream() async throws(NetworkError) -> any HTTP3Stream {
    try await openStream(direction: .unidirectional)
  }

  private func openStream(direction: NWProtocolQUIC.Options.Direction) async throws(NetworkError)
    -> any HTTP3Stream
  {
    let options = NWProtocolQUIC.Options()
    options.direction = direction
    guard let connection = group.extract(connectionTo: nil, using: options) else {
      throw NetworkError(.connectionLost, "no QUIC stream could be opened")
    }
    return try await NetworkFrameworkQUICStream.start(connection, queue: queue)
  }

  private func accept(_ connection: NWConnection) {
    Task {
      guard let stream = try? await NetworkFrameworkQUICStream.start(connection, queue: queue)
      else { return }
      let waiter = incoming.withLock {
        incoming -> CheckedContinuation<(any HTTP3Stream)?, Never>? in
        guard let waiter = incoming.waiter else {
          incoming.streams.append(stream)
          return nil
        }
        incoming.waiter = nil
        return waiter
      }
      waiter?.resume(returning: stream)
    }
  }

  private func endIncoming() {
    let waiter = incoming.withLock { incoming -> CheckedContinuation<(any HTTP3Stream)?, Never>? in
      incoming.isEnded = true
      defer { incoming.waiter = nil }
      return incoming.waiter
    }
    waiter?.resume(returning: nil)
  }

  func acceptUnidirectionalStream() async -> (any HTTP3Stream)? {
    await withCheckedContinuation { continuation in
      let ready = incoming.withLock { incoming -> (any HTTP3Stream)?? in
        if !incoming.streams.isEmpty { return incoming.streams.removeFirst() }
        if incoming.isEnded { return .some(nil) }
        incoming.waiter = continuation
        return .none
      }
      if let ready { continuation.resume(returning: ready) }
    }
  }

  /// Cancels the connection, without the error code, as `NetworkFrameworkQUICStream.reset`
  /// does and for the same reason.
  func close(code: UInt64) {
    group.cancel()
  }
}

/// One QUIC stream on Network.framework.
final class NetworkFrameworkQUICStream: HTTP3Stream {
  private let connection: NWConnection
  private let queue: DispatchQueue
  let id: UInt64
  private let isReceiveComplete = Atomic(false)

  private init(connection: NWConnection, queue: DispatchQueue, id: UInt64) {
    self.connection = connection
    self.queue = queue
    self.id = id
  }

  /// Starts the stream and reads its ID once it is ready.
  static func start(_ connection: NWConnection, queue: DispatchQueue) async throws(NetworkError)
    -> NetworkFrameworkQUICStream
  {
    let ready = OneShotResult<Void>()
    try await ready.wait(
      start: {
        connection.stateUpdateHandler = { state in
          switch state {
          case .ready: ready.deliver(.success(()))
          case .waiting(let error), .failed(let error):
            ready.deliver(.failure(NetworkErrorMapping.map(error)))
          case .cancelled:
            ready.deliver(.failure(NetworkError(.cancelled, "the stream was cancelled")))
          default: break
          }
        }
        connection.start(queue: queue)
      },
      onCancel: { connection.cancel() })
    let metadata =
      connection.metadata(definition: NWProtocolQUIC.definition) as? NWProtocolQUIC.Metadata
    return NetworkFrameworkQUICStream(
      connection: connection, queue: queue, id: metadata?.streamIdentifier ?? 0)
  }

  func send(_ bytes: [UInt8], isFinal: Bool) async throws(NetworkError) {
    let sent = OneShotResult<Void>()
    try await sent.wait(
      start: {
        connection.send(
          content: bytes.isEmpty ? nil : Data(bytes),
          contentContext: isFinal ? .finalMessage : .defaultStream,
          isComplete: isFinal,
          completion: .contentProcessed { error in
            sent.deliver(error.map { .failure(NetworkErrorMapping.map($0)) } ?? .success(()))
          })
      },
      onCancel: { [connection] in connection.cancel() })
  }

  func receive() async throws(NetworkError) -> [UInt8]? {
    if isReceiveComplete.load(ordering: .relaxed) { return nil }
    let received = OneShotResult<[UInt8]?>()
    return try await received.wait(
      start: {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) {
          [self] data, _, isComplete, error in
          if isComplete { isReceiveComplete.store(true, ordering: .relaxed) }
          if let data, !data.isEmpty {
            received.deliver(.success(Array(data)))
          } else if let error {
            received.deliver(.failure(NetworkErrorMapping.map(error)))
          } else {
            received.deliver(.success(nil))
          }
        }
      },
      onCancel: { [connection] in connection.cancel() })
  }

  /// Cancels the stream, without its error code: reading the stream's metadata to set the
  /// code blocks, the connection actor when called from there and every stream when called
  /// on the connection's queue (seen with cloudflare-quic.com, which opens a stream of an
  /// unknown type that is reset; #552).
  func reset(code: UInt64) {
    connection.cancel()
  }
}

/// Opens QUIC sessions with Network.framework.
struct NetworkFrameworkQUICConnector: QUICConnector {
  var timeout: Duration

  func connect(to endpoint: HTTP1Endpoint, port: UInt16) async throws(NetworkError)
    -> any HTTP3Session
  {
    try await NetworkFrameworkQUICSession.connect(to: endpoint, port: port, timeout: timeout)
  }
}
