import Synchronization

@testable import Fetch

/// A fake server under `HTTP1Client` that never touches the network. Each connection it
/// accepts plays the next script: one turn per request it is sent, its bytes handed out a
/// few at a time. It records the connections it opened.
final class ScriptedConnector: HTTP1Connector {
  private let scripts: Mutex<[[ScriptedTransport.Turn]]>
  private let opened = Mutex<[ScriptedTransport]>([])
  let pieceSize: Int
  /// The forward proxy its connections go to, if any.
  let forwardProxy: ProxyServer?

  init(
    _ scripts: [[ScriptedTransport.Turn]], pieceSize: Int = 5, forwardProxy: ProxyServer? = nil
  ) {
    self.scripts = Mutex(scripts)
    self.pieceSize = pieceSize
    self.forwardProxy = forwardProxy
  }

  var transports: [ScriptedTransport] { opened.withLock { $0 } }

  func connect(to endpoint: HTTP1Endpoint) async throws(NetworkError) -> any HTTP1Transport {
    let turns = scripts.withLock { $0.isEmpty ? nil : $0.removeFirst() }
    guard let turns else { throw NetworkError(.cannotConnect, "no more scripted connections") }
    let transport = ScriptedTransport(
      turns: turns, pieceSize: pieceSize, forwardProxy: forwardProxy)
    opened.withLock { $0.append(transport) }
    return transport
  }
}

/// One scripted connection.
final class ScriptedTransport: HTTP1Transport {
  enum Turn: Sendable {
    /// Answers a request with these bytes and stays open.
    case respond([UInt8])
    /// Answers with these bytes, then closes.
    case respondThenClose([UInt8])
    /// Closes without answering, as a server does with a connection it timed out.
    case close
    /// Fails the write of the request with this kind of error.
    case failSend(NetworkError.Kind)
  }

  private struct State {
    var turns: [Turn]
    var pending: [UInt8] = []
    var isClosedByServer = false
    var isClosedByClient = false
    var sent: [[UInt8]] = []
    var receiveCount = 0
  }

  private let state: Mutex<State>
  private let pieceSize: Int
  let forwardProxy: ProxyServer?

  init(turns: [Turn], pieceSize: Int, forwardProxy: ProxyServer? = nil) {
    state = Mutex(State(turns: turns))
    self.pieceSize = pieceSize
    self.forwardProxy = forwardProxy
  }

  /// What the client wrote, one entry per `send`.
  var sent: [[UInt8]] { state.withLock { $0.sent } }
  var receiveCount: Int { state.withLock { $0.receiveCount } }
  var isClosedByClient: Bool { state.withLock { $0.isClosedByClient } }

  func send(_ bytes: [UInt8]) async throws(NetworkError) {
    try state.withLock { state throws(NetworkError) in
      guard !state.isClosedByClient else { throw NetworkError(.cancelled, "closed") }
      state.sent.append(bytes)
      guard !state.turns.isEmpty else {
        state.isClosedByServer = true
        return
      }
      switch state.turns.removeFirst() {
      case .respond(let response): state.pending += response
      case .respondThenClose(let response):
        state.pending += response
        state.isClosedByServer = true
      case .close: state.isClosedByServer = true
      case .failSend(let kind): throw NetworkError(kind, "the scripted write failed")
      }
    }
  }

  func receive() async throws(NetworkError) -> [UInt8]? {
    try state.withLock { state throws(NetworkError) in
      guard !state.isClosedByClient else { throw NetworkError(.cancelled, "closed") }
      state.receiveCount += 1
      if !state.pending.isEmpty {
        let piece = Array(state.pending.prefix(pieceSize))
        state.pending.removeFirst(piece.count)
        return piece
      }
      if state.isClosedByServer { return nil }
      throw NetworkError(.timedOut, "the script has nothing more to send")
    }
  }

  func close() {
    state.withLock { $0.isClosedByClient = true }
  }
}
