/// One connection's bytes, under the HTTP/1.1 client: Network.framework's in the app, a
/// scripted server in the tests. It knows nothing of HTTP.
protocol HTTP1Transport: AnyObject, Sendable {
  /// Writes `bytes` to the connection.
  func send(_ bytes: [UInt8]) async throws(NetworkError)

  /// The next bytes the server sent, never empty, or `nil` once it has closed the connection.
  func receive() async throws(NetworkError) -> [UInt8]?

  /// Closes the connection. Pending and later calls fail.
  func close()

  /// The HTTP proxy the connection goes to, which forwards requests that name their target in
  /// absolute form; nil for a connection to the server itself (or through a tunnel).
  var forwardProxy: ProxyServer? { get }
}

extension HTTP1Transport {
  var forwardProxy: ProxyServer? { nil }

  /// Whether the connection goes to an HTTP proxy that forwards requests.
  var isForwardProxy: Bool { forwardProxy != nil }
}

/// Opens connections.
protocol HTTP1Connector: Sendable {
  func connect(to endpoint: HTTP1Endpoint) async throws(NetworkError) -> any HTTP1Transport
}
