import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Connections that echo every message back and close cleanly, except to a URL whose host is
/// `blocked`, which the page's `connect-src` blocks: enough for an engine's tests. The page's
/// own goes over the network.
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
      client.closed(code: nil, reason: "", wasClean: false)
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

/// What a client heard, in order.
@MainActor
private final class RecordingClient: WebSocketClient {
  var heard: [String] = []

  func connectionEstablished(protocol: String, extensions: String) {
    heard.append("open \(`protocol`)")
  }

  func received(_ message: WebSocketMessage) {
    heard.append("message \(message)")
  }

  func failed() {
    heard.append("failed")
  }

  func closed(code: Int?, reason: String, wasClean: Bool) {
    heard.append("closed \(code ?? 0) \(reason) \(wasClean)")
  }

  func report(_ violations: [SecurityPolicyViolation]) {
    heard.append(contentsOf: violations.map { "violation \($0.effectiveDirective)" })
  }
}

@MainActor
@Suite struct WebSocketConnectingTests {
  @Test func aConnectionTellsItsClientWhatHappens() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<p>text</p>")
    let client = RecordingClient()

    let connection = EchoWebSockets().connect(
      WebSocketRequest(url: "ws://echo/", protocols: ["chat"]), document: document, in: tree.dom,
      client: client)
    connection.send(.text("hi"))
    connection.close(code: 1000, reason: "done")

    #expect(client.heard == ["open chat", "message text(\"hi\")", "closed 1000 done true"])
  }

  @Test func aBlockedConnectionReportsItsViolationsAndFails() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<p>text</p>")
    let client = RecordingClient()

    _ = EchoWebSockets().connect(
      WebSocketRequest(url: "ws://blocked/"), document: document, in: tree.dom, client: client)

    #expect(client.heard == ["violation connect-src", "failed", "closed 0  false"])
  }
}
