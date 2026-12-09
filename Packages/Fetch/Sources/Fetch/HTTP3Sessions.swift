/// Opens QUIC sessions that agreed on `h3` to an endpoint's host at a port.
protocol QUICConnector: Sendable {
  func connect(to endpoint: HTTP1Endpoint, port: UInt16) async throws(NetworkError)
    -> any HTTP3Session
}

/// HTTP/3 for `https` endpoints that offered it (`Alt-Svc`): one connection per endpoint, opened
/// by the first request while the others wait for it, and given up for the TCP protocols when
/// QUIC does not connect, when the endpoint failed lately, or when a request is refused
/// (RFC 7838 section 2.4, RFC 9114 section 3.3).
///
/// https://www.rfc-editor.org/rfc/rfc9114#section-3.1
struct HTTP3Route: Sendable {
  let connector: any QUICConnector
  let sessions: HTTP3Sessions
  let altServices: AltServices

  /// The response over HTTP/3, or nil when the request should go over TCP instead.
  func send(_ request: Request, to endpoint: HTTP1Endpoint) async throws(NetworkError) -> Response?
  {
    guard let port = altServices.http3Port(for: endpoint) else { return nil }
    let connection: HTTP3Connection
    do {
      connection = try await sessions.connection(for: endpoint, port: port, connector: connector)
    } catch {
      altServices.markBroken(endpoint)
      return nil
    }
    do throws(HTTP2StreamFailure) {
      let response = try await connection.send(request)
      altServices.record(response.headerList.get("Alt-Svc"), for: endpoint)
      return response
    } catch {
      let isLost = await !connection.isUsable
      if isLost { await sessions.forget(connection, for: endpoint) }
      let mayRetry =
        error.isRefused || (isLost && request.method.isIdempotent && error.error.kind != .cancelled)
      guard mayRetry, !Task.isCancelled else { throw error.error }
      return nil
    }
  }
}

/// The HTTP/3 connections, one per endpoint.
actor HTTP3Sessions {
  private var connections: [HTTP1Endpoint: HTTP3Connection] = [:]
  private var opening: [HTTP1Endpoint: Task<HTTP3Connection, any Error>] = [:]

  func connection(for endpoint: HTTP1Endpoint, port: UInt16, connector: any QUICConnector)
    async throws(NetworkError) -> HTTP3Connection
  {
    if let connection = connections[endpoint], await connection.isUsable { return connection }
    connections[endpoint] = nil
    let task =
      opening[endpoint]
      ?? Task {
        let session = try await connector.connect(to: endpoint, port: port)
        let connection = HTTP3Connection(session: session)
        try await connection.start()
        return connection
      }
    opening[endpoint] = task
    defer { opening[endpoint] = nil }
    do {
      let connection = try await task.value
      connections[endpoint] = connection
      return connection
    } catch let error as NetworkError {
      throw error
    } catch {
      throw NetworkError(.other, String(describing: error))
    }
  }

  func forget(_ connection: HTTP3Connection, for endpoint: HTTP1Endpoint) {
    if connections[endpoint] === connection { connections[endpoint] = nil }
  }
}
