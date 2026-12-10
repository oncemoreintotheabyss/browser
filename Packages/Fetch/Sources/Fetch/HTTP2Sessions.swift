/// Which protocol each `https` endpoint speaks, and its HTTP/2 connection when it speaks `h2`.
/// The first request to an endpoint connects offering `h2` and `http/1.1` by ALPN: when the
/// server picks `h2`, the connection becomes the endpoint's HTTP/2 connection, which later
/// requests share; otherwise it joins the HTTP/1.1 pool as an idle connection, saving a TLS
/// handshake, and the endpoint is remembered as HTTP/1.1, which the pool connects to without
/// ALPN from then on. Requests that arrive while the first one connects wait for it rather
/// than connecting too.
///
/// https://www.rfc-editor.org/rfc/rfc9113#section-3.2
actor HTTP2Sessions {
  private var connections: [HTTP1Endpoint: HTTP2Connection] = [:]
  private var http1Endpoints: Set<HTTP1Endpoint> = []
  private var opening: [HTTP1Endpoint: Task<HTTP2Connection?, any Error>] = [:]

  /// The endpoint's HTTP/2 connection, opening one if it is not yet known to speak HTTP/1.1;
  /// nil when it speaks HTTP/1.1, in which case the connection that found out is in `pool`.
  func connection(
    for endpoint: HTTP1Endpoint,
    connector: any ALPNConnector,
    pool: HTTP1ConnectionPool
  ) async throws(NetworkError) -> HTTP2Connection? {
    if let connection = connections[endpoint], await connection.isUsable { return connection }
    connections[endpoint] = nil
    guard !http1Endpoints.contains(endpoint) else { return nil }
    let task =
      opening[endpoint] ?? Task { try await open(endpoint, connector: connector, pool: pool) }
    opening[endpoint] = task
    defer { opening[endpoint] = nil }
    do {
      return try await task.value
    } catch let error as NetworkError {
      throw error
    } catch {
      throw NetworkError(.other, String(describing: error))
    }
  }

  /// Forgets a connection that can no longer take requests.
  func forget(_ connection: HTTP2Connection, for endpoint: HTTP1Endpoint) {
    if connections[endpoint] === connection { connections[endpoint] = nil }
  }

  private func open(
    _ endpoint: HTTP1Endpoint,
    connector: any ALPNConnector,
    pool: HTTP1ConnectionPool
  ) async throws(NetworkError) -> HTTP2Connection? {
    let negotiated = try await connector.connect(offeringHTTP2To: endpoint)
    guard negotiated.isHTTP2 else {
      http1Endpoints.insert(endpoint)
      pool.adopt(negotiated.transport, for: endpoint)
      return nil
    }
    let connection = HTTP2Connection(transport: negotiated.transport)
    await connection.start()
    connections[endpoint] = connection
    return connection
  }
}

/// Opens TLS connections that offer `h2` and `http/1.1` by ALPN.
protocol ALPNConnector: Sendable {
  func connect(offeringHTTP2To endpoint: HTTP1Endpoint) async throws(NetworkError)
    -> NegotiatedTransport
}

/// A connection and whether the server chose `h2`.
struct NegotiatedTransport: Sendable {
  var transport: any HTTP1Transport
  var isHTTP2: Bool
}
