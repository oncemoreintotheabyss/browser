import DOM
import ScriptEngineInterface

/// Connections that echo every message back and close cleanly, except to a URL whose host is
/// `blocked`, which the page's `connect-src` blocks: the page's network, for the bindings'
/// `WebSocket`.
@MainActor
final class EchoWebSockets: WebSocketConnecting {
  func connect(
    _ request: WebSocketRequest, document: NodeID, in tree: DOMTree,
    client: any WebSocketClient
  ) -> any WebSocketConnection {
    let connection = EchoConnection(client: client)
    if request.url.hasPrefix("ws://blocked/") {
      client.report([
        SecurityPolicyViolation(
          effectiveDirective: "connect-src", blockedURI: request.url,
          originalPolicy: "connect-src 'self'", isReportOnly: false)
      ])
      client.failed()
      client.closed(code: 1006, reason: "", wasClean: false)
    } else {
      client.connectionEstablished(protocol: request.protocols.first ?? "", extensions: "")
    }
    return connection
  }
}

/// One echoing connection.
@MainActor
final class EchoConnection: WebSocketConnection {
  private weak var client: (any WebSocketClient)?

  init(client: any WebSocketClient) {
    self.client = client
  }

  func send(_ message: WebSocketMessage) {
    client?.received(message)
  }

  func close(code: Int?, reason: String) {
    client?.closed(code: code ?? 1005, reason: reason, wasClean: true)
  }
}
