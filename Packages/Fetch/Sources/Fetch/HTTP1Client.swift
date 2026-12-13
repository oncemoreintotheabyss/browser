/// HTTP/1.1 over connections a connector opens (RFC 9112): writes the request, reads the
/// response's head with `HTTP1ResponseParser`, and hands back the response with its body as a
/// stream that reads the connection only as fast as it is read. A response that is not HTTP is
/// a `badServerResponse`, and one cut short a `connectionLost`.
///
/// Persistent connections go back to the pool once their response has been read, and an
/// idempotent request takes one from there. A server may close an idle connection just as a
/// request is sent on it, so a request that gets no response at all on a reused connection is
/// sent once more on a new one (RFC 9112 section 9.3.1). A request that is not idempotent
/// always gets a new connection, since it must not be sent twice. New connections wait their
/// turn when the endpoint already has as many open as the pool allows.
///
/// https://www.rfc-editor.org/rfc/rfc9112
struct HTTP1Client: Sendable {
  let connector: any HTTP1Connector
  let pool: HTTP1ConnectionPool
  /// Credentials for forward proxies that ask for them; nil passes their 407s on.
  let proxyAuthentication: ProxyAuthentication?

  init(
    connector: any HTTP1Connector, pool: HTTP1ConnectionPool = HTTP1ConnectionPool(),
    proxyAuthentication: ProxyAuthentication? = nil
  ) {
    self.connector = connector
    self.pool = pool
    self.proxyAuthentication = proxyAuthentication
  }

  /// A response, and the forward proxy it came through with the credential sent to it.
  struct ProxiedResponse {
    var response: Response
    var proxy: ProxyServer?
    var credential: ProxyCredential?
  }

  /// Sends the request once, on a reused connection or a new one.
  func sendOnce(_ request: Request) async throws(NetworkError) -> ProxiedResponse {
    let endpoint = try HTTP1Endpoint(request: request)
    if request.method.isIdempotent, !request.forcesNewConnection, let reused = pool.take(endpoint) {
      do {
        return try await exchange(request, on: reused, endpoint)
      } catch {
        guard error.isRetryable else { throw error.error }
      }
    }
    let transport = try await pool.open(endpoint, with: connector)
    do {
      return try await exchange(request, on: transport, endpoint)
    } catch {
      throw error.error
    }
  }

  /// A failed exchange, and whether it failed before any byte of a response arrived.
  struct ExchangeFailure: Error {
    var error: NetworkError
    var isBeforeResponse: Bool

    /// Whether a request that failed this way on a reused connection may go out again: no
    /// byte of a response came, and the failure was the connection's, not the fetch being
    /// cancelled or the server taking too long. A connection the server closed while it sat
    /// idle can fail a write with an error that reads as anything from "reset" to "cancelled".
    var isRetryable: Bool {
      isBeforeResponse && !Task.isCancelled && error.kind != .timedOut
    }
  }

  /// Writes the request, with `Proxy-Authorization` when a forward proxy has an entry, and
  /// reads the response's head; the body follows as it is read. Closes the connection when it
  /// fails.
  private func exchange(
    _ request: Request,
    on transport: any HTTP1Transport,
    _ endpoint: HTTP1Endpoint
  ) async throws(ExchangeFailure) -> ProxiedResponse {
    var reading = HeadReading(
      parser: HTTP1ResponseParser(isHeadRequest: request.method == .head))
    let proxy = transport.forwardProxy
    let target = HTTP1Request.target(
      of: request.currentURL, isAbsoluteForm: transport.isForwardProxy)
    let authorization = proxy.flatMap {
      proxyAuthentication?.authorization(
        for: $0, method: request.method.rawValue, uri: target)
    }
    let credential = authorization?.credential
    var wireRequest = request
    if let authorization {
      wireRequest.headerList.set(name: "Proxy-Authorization", value: authorization.value)
    }
    do {
      try await transport.send(
        HTTP1Request.bytes(for: wireRequest, isAbsoluteForm: transport.isForwardProxy))
      var response = try await reading.head(from: transport)
      let release: @Sendable (any HTTP1Transport, Bool) -> Void = { [pool] transport, isReusable in
        if isReusable { pool.put(transport, for: endpoint) } else { transport.close() }
      }
      switch try reading.nextEvent() {
      case .end, .head:
        release(transport, reading.parser.isPersistent && reading.parser.unreadByteCount == 0)
        response.body = .bytes([])
      case .body(let bytes):
        response.body = .stream(reading.bodyReader(transport, pending: bytes, release).stream)
      case nil:
        response.body = .stream(reading.bodyReader(transport, pending: nil, release).stream)
      }
      return ProxiedResponse(response: response, proxy: proxy, credential: credential)
    } catch {
      transport.close()
      throw ExchangeFailure(error: error, isBeforeResponse: !reading.hasReceived)
    }
  }
}

/// The parser and the state of the connection while a response's head is read.
private struct HeadReading {
  var parser: HTTP1ResponseParser
  var isEndOfStream = false
  /// Whether any byte of the response has arrived.
  var hasReceived = false

  mutating func nextEvent() throws(NetworkError) -> HTTP1ResponseParser.Event? {
    do {
      return try parser.next(isEndOfStream: isEndOfStream)
    } catch {
      throw error.networkError
    }
  }

  /// Receives until the head is in.
  mutating func head(from transport: any HTTP1Transport) async throws(NetworkError) -> Response {
    while true {
      if case .head(let response) = try nextEvent() { return response }
      if isEndOfStream { throw NetworkError(.connectionLost, "the connection closed early") }
      if let bytes = try await transport.receive() {
        hasReceived = true
        parser.append(bytes)
      } else {
        isEndOfStream = true
      }
    }
  }

  func bodyReader(
    _ transport: any HTTP1Transport,
    pending: [UInt8]?,
    _ release: @escaping @Sendable (any HTTP1Transport, Bool) -> Void
  ) -> HTTP1BodyReader {
    HTTP1BodyReader(
      transport: transport,
      parser: parser,
      pending: pending,
      isEndOfStream: isEndOfStream,
      release: release
    )
  }
}
