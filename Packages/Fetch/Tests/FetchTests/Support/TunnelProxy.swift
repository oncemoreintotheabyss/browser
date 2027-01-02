import Foundation
import Network
import Synchronization

/// A proxy on a loopback port that keeps what each client says first, before any tunnel. It
/// answers CONNECT by opening a tunnel to `target`, whatever host the client named, so a test
/// can use a name that does not exist; with no target it hangs up on every client.
final class TunnelProxy: Sendable {
  private let listener: NWListener
  private let queue = DispatchQueue(label: "Fetch.TunnelProxy")
  private let target: UInt16?
  private let heads = Mutex<[Data]>([])
  private let arrivals = AsyncStream<Data>.makeStream()

  init(target: UInt16?) throws {
    self.target = target
    listener = try NWListener(using: .tcp, on: .any)
  }

  /// The first thing each client said, in order.
  var firstWords: [Data] { heads.withLock { $0 } }

  /// Waits for a client, and gives the first thing it says.
  func nextFirstWords() async -> Data? {
    await arrivals.stream.first { _ in true }
  }

  /// The request line of each client's CONNECT.
  var requestLines: [String] {
    firstWords.map { head in
      String(String(decoding: head, as: UTF8.self).prefix { $0 != "\r\n" })
    }
  }

  /// Starts listening; the port once it is ready.
  func start() async -> UInt16 {
    let (ports, found) = AsyncStream<UInt16>.makeStream()
    listener.stateUpdateHandler = { [listener] state in
      guard case .ready = state, let port = listener.port?.rawValue else { return }
      found.yield(port)
      found.finish()
    }
    listener.newConnectionHandler = { [self] client in
      client.start(queue: queue)
      client.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [self] data, _, _, _ in
        heads.withLock { $0.append(data ?? Data()) }
        arrivals.continuation.yield(data ?? Data())
        openTunnel(from: client)
      }
    }
    listener.start(queue: queue)
    return await ports.first { _ in true } ?? 0
  }

  func stop() {
    listener.cancel()
  }

  private func openTunnel(from client: NWConnection) {
    guard let target, let port = NWEndpoint.Port(rawValue: target) else { return client.cancel() }
    let server = NWConnection(host: "127.0.0.1", port: port, using: .tcp)
    server.start(queue: queue)
    client.send(
      content: Data("HTTP/1.1 200 Connection established\r\n\r\n".utf8), completion: .idempotent)
    relay(from: client, to: server)
    relay(from: server, to: client)
  }

  private func relay(from source: NWConnection, to destination: NWConnection) {
    source.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [self] data, _, _, error in
      guard error == nil, let data else { return destination.cancel() }
      destination.send(content: data, completion: .idempotent)
      relay(from: source, to: destination)
    }
  }
}
