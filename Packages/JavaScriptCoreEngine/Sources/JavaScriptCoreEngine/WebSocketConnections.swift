import Foundation
import JavaScriptCore
import ScriptEngineInterface

/// A realm's WebSocket connections, by the small integer the binding scripts hold for each,
/// until each closes.
@MainActor
final class WebSocketConnections {
  private var connections: [Int: any WebSocketConnection] = [:]
  private var listeners: [Int: WebSocketListener] = [:]
  private var lastID = 0

  /// Connects through the page, the listener telling the script what happens; nil when the
  /// realm has no page network or no document.
  func connect(
    _ request: WebSocketRequest, bindings: DOMBindings, listener: JSValue
  ) -> Int? {
    guard let webSockets = bindings.host.webSockets, let document = bindings.host.document else {
      return nil
    }
    lastID += 1
    let id = lastID
    let client = WebSocketListener(bindings: bindings, listener: listener) { [weak self] in
      self?.connections[id] = nil
      self?.listeners[id] = nil
    }
    listeners[id] = client
    let connection = webSockets.connect(
      request, document: document, in: bindings.host.tree.dom, client: client)
    if !client.isClosed { connections[id] = connection }
    return id
  }

  func send(_ message: WebSocketMessage, on id: Int) {
    connections[id]?.send(message)
  }

  func close(_ id: Int, code: Int?, reason: String) {
    connections[id]?.close(code: code, reason: reason)
  }
}

/// What a connection tells its `WebSocket`, each a task that calls the script's listener:
/// `("open", protocol, extensions)`, `("text", data)`, `("binary", bytes)`, `("fail")`,
/// `("close", code, reason, wasClean)`, or `("violations", violations)`.
@MainActor
final class WebSocketListener: WebSocketClient {
  private weak var bindings: DOMBindings?
  private var listener: JSValue?
  private let onClose: @MainActor () -> Void
  private(set) var isClosed = false

  init(bindings: DOMBindings, listener: JSValue, onClose: @escaping @MainActor () -> Void) {
    self.bindings = bindings
    self.listener = listener
    self.onClose = onClose
  }

  func connectionEstablished(protocol: String, extensions: String) {
    queue(["open", `protocol`, extensions])
  }

  func received(_ message: WebSocketMessage) {
    switch message {
    case .text(let text): queue(["text", text])
    case .binary(let bytes): queue(["binary", ByteString.string(of: bytes)])
    }
  }

  func failed() {
    queue(["fail"])
  }

  func closed(code: Int, reason: String, wasClean: Bool) {
    queue(["close", code, reason, wasClean])
    isClosed = true
    listener = nil
    onClose()
  }

  func report(_ violations: [SecurityPolicyViolation]) {
    let objects = violations.map { violation in
      [
        "effectiveDirective": violation.effectiveDirective,
        "blockedURI": violation.blockedURI,
        "sample": violation.sample,
        "originalPolicy": violation.originalPolicy,
        "disposition": violation.isReportOnly ? "report" : "enforce",
      ] as NSDictionary
    }
    queue(["violations", objects])
  }

  /// Calls the listener in a task of its own, or at once for a realm with no timers.
  private func queue(_ arguments: [Any]) {
    guard let bindings, let listener else { return }
    guard let timers = bindings.host.timers else {
      bindings.callFromHost(listener, withArguments: arguments)
      return
    }
    _ = timers.startTimer(timeout: 0, isRepeating: false) { [weak bindings] in
      bindings?.callFromHost(listener, withArguments: arguments)
    }
  }
}
