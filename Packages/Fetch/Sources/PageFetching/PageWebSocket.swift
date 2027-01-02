import Fetch
import ScriptEngineInterface
import WebURL

/// One of a document's WebSocket connections: it opens, hands what arrives to its `WebSocket`,
/// and sends what that gives it, in order.
@MainActor
final class PageWebSocket: WebSocketConnection {
  private enum Outgoing {
    case close(code: Int?, reason: String)
    case message(WebSocketMessage)
  }

  /// The `WebSocket`; nil once it has been told of the close, or its document is gone.
  private var listener: (any WebSocketClient)?
  /// How long a server has to take the close of a document that is gone.
  private static let closingTime = Duration.seconds(2)

  private let outgoing = AsyncStream<Outgoing>.makeStream()
  private var isEstablished = false
  private var task: Task<Void, Never>?

  init(listener: any WebSocketClient) {
    self.listener = listener
  }

  /// Opens the connection and serves it until it closes, then calls `ended`.
  func open(
    _ request: WebSocketRequest, through fetcher: Fetcher, client: RequestClient,
    ended: @escaping @MainActor () -> Void
  ) {
    var client = client
    client.violationReporter = WebSocketViolations { [weak self] in self?.listener?.report([$0]) }
    task = Task {
      if let url = WebURL(request.url),
        let channel = try? await fetcher.establishWebSocketConnection(
          url: url, protocols: request.protocols, client: client)
      {
        await serve(channel)
      } else {
        end(code: 1006, reason: "", wasClean: false)
      }
      ended()
    }
  }

  func send(_ message: WebSocketMessage) {
    outgoing.continuation.yield(.message(message))
  }

  func close(code: Int?, reason: String) {
    guard isEstablished else {
      task?.cancel()
      return end(code: 1006, reason: "", wasClean: false)
    }
    outgoing.continuation.yield(.close(code: code, reason: reason))
  }

  /// Closes the connection of a document that is gone.
  func goAway() {
    listener = nil
    guard isEstablished else {
      task?.cancel()
      return
    }
    outgoing.continuation.yield(.close(code: 1001, reason: ""))
    outgoing.continuation.finish()
    Task { [task] in
      try? await Task.sleep(for: Self.closingTime)
      task?.cancel()
    }
  }

  /// Serves the open connection until it closes, or until what a document that is gone left to
  /// send is sent.
  private func serve(_ channel: WebSocketChannel) async {
    guard listener != nil else { return await channel.close(code: 1001, reason: "") }
    isEstablished = true
    listener?.connectionEstablished(
      protocol: channel.selectedProtocol, extensions: channel.extensions)
    await withTaskGroup(of: Void.self) { group in
      group.addTask { await self.receive(from: channel) }
      group.addTask { await self.sendAll(to: channel) }
      await group.next()
      group.cancelAll()
    }
  }

  private func receive(from channel: WebSocketChannel) async {
    while true {
      switch await channel.receive() {
      case .closed(let code, let reason, let wasClean):
        return end(code: code, reason: reason, wasClean: wasClean)
      case .message(.binary(let bytes)): listener?.received(.binary(bytes))
      case .message(.text(let text)): listener?.received(.text(text))
      }
    }
  }

  private func sendAll(to channel: WebSocketChannel) async {
    for await next in outgoing.stream {
      switch next {
      case .close(let code, let reason): await channel.close(code: code, reason: reason)
      case .message(.binary(let bytes)): try? await channel.send(.binary(bytes))
      case .message(.text(let text)): try? await channel.send(.text(text))
      }
    }
  }

  /// Tells the `WebSocket`, once, that the connection is closed; one that broke, or never
  /// opened, has failed first.
  private func end(code: Int, reason: String, wasClean: Bool) {
    guard let listener else { return }
    self.listener = nil
    if !wasClean { listener.failed() }
    listener.closed(code: code, reason: reason, wasClean: wasClean)
  }
}
