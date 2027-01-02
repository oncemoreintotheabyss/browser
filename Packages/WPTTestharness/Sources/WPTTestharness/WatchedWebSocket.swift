import ScriptEngineInterface

/// One of the page's WebSocket connections: passes on what its `WebSocket` sends and what
/// happens on it, and tells the run's `WatchedWebSockets` of each.
@MainActor
final class WatchedWebSocket: WebSocketConnection, WebSocketClient {
  private let number: Int
  /// The `WebSocket`; nil once it is closed.
  private var client: (any WebSocketClient)?
  /// The caller's connection; nil until it is made, and once it is closed.
  private var connection: (any WebSocketConnection)?
  private weak var webSockets: WatchedWebSockets?

  init(number: Int, client: any WebSocketClient, webSockets: WatchedWebSockets) {
    self.number = number
    self.client = client
    self.webSockets = webSockets
  }

  /// Passes what the `WebSocket` sends to `connection`, unless it closed while it was made.
  func follow(_ connection: any WebSocketConnection) {
    if client != nil { self.connection = connection }
  }

  func send(_ message: WebSocketMessage) {
    webSockets?.sent(on: number, isEventCertain: false)
    connection?.send(message)
  }

  func close(code: Int?, reason: String) {
    webSockets?.sent(on: number, isEventCertain: true)
    connection?.close(code: code, reason: reason)
  }

  func connectionEstablished(protocol: String, extensions: String) {
    client?.connectionEstablished(protocol: `protocol`, extensions: extensions)
    webSockets?.opened(number)
    webSockets?.eventCame()
  }

  func received(_ message: WebSocketMessage) {
    client?.received(message)
    webSockets?.eventCame()
  }

  func failed() {
    client?.failed()
    webSockets?.eventCame()
  }

  func closed(code: Int, reason: String, wasClean: Bool) {
    client?.closed(code: code, reason: reason, wasClean: wasClean)
    client = nil
    connection = nil
    webSockets?.closed(number)
    webSockets?.eventCame()
  }

  func report(_ violations: [SecurityPolicyViolation]) {
    client?.report(violations)
    webSockets?.eventCame()
  }
}
