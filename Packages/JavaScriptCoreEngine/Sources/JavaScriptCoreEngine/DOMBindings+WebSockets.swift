import JavaScriptCore
import ScriptEngineInterface

/// Native functions behind `WebSocket`: the page's ``WebSocketConnecting`` establishes the
/// connection and runs the protocol, `Bindings/WebSocket.js` keeps the object and fires its
/// events. Binary data crosses as a byte string.
///
/// https://websockets.spec.whatwg.org/#the-websocket-interface
extension DOMBindings {
  func installWebSocketFunctions() {
    // `connectWebSocket(url, protocols, listener)`: the connection's ID, or nothing when the
    // page has no network for it.
    define("connectWebSocket") { [unowned self] arguments in
      guard arguments.values.count > 2 else { return .nothing }
      let request = WebSocketRequest(
        url: arguments.string(0), protocols: arguments.strings(1), client: self.host.resourceClient)
      let id = self.webSocketConnections.connect(
        request, bindings: self, listener: arguments.values[2])
      return id.map { .number($0) } ?? .nothing
    }
    // `sendWebSocket(id, "text" or "binary", data)`.
    define("sendWebSocket") { [unowned self] arguments in
      let data = arguments.string(2)
      let message: WebSocketMessage =
        arguments.string(1) == "binary" ? .binary(ByteString.bytes(of: data)) : .text(data)
      self.webSocketConnections.send(message, on: Int(arguments.values[0].toInt32()))
      return .nothing
    }
    // `closeWebSocket(id, code, reason)`, the code null when none was given.
    define("closeWebSocket") { [unowned self] arguments in
      let code = arguments.values[1]
      self.webSocketConnections.close(
        Int(arguments.values[0].toInt32()), code: code.isNull ? nil : Int(code.toInt32()),
        reason: arguments.string(2))
      return .nothing
    }
  }
}
