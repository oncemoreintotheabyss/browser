/// HTTP/1.1 over connections a connector opens (RFC 9112): writes the request, reads the
/// response's head with `HTTP1ResponseParser`, and hands back the response with its body as a
/// stream that reads the connection only as fast as it is read. A response that is not HTTP is
/// a `badServerResponse`, and one cut short a `connectionLost`.
///
/// https://www.rfc-editor.org/rfc/rfc9112
struct HTTP1Client: Sendable {
  let connector: any HTTP1Connector

  func send(_ request: Request) async throws(NetworkError) -> Response {
    let endpoint = try HTTP1Endpoint(url: request.currentURL)
    let transport = try await connector.connect(to: endpoint)
    do {
      return try await exchange(request, on: transport)
    } catch {
      transport.close()
      throw error
    }
  }

  /// Writes the request and reads the response's head; the body follows as it is read.
  private func exchange(_ request: Request, on transport: any HTTP1Transport)
    async throws(NetworkError) -> Response
  {
    try await transport.send(HTTP1Request.bytes(for: request))
    var reading = HeadReading(
      parser: HTTP1ResponseParser(isHeadRequest: request.method == .head))
    var response = try await reading.head(from: transport)
    let release: @Sendable (any HTTP1Transport, Bool) -> Void = { transport, _ in
      transport.close()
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
    return response
  }
}

/// The parser and the state of the connection while a response's head is read.
private struct HeadReading {
  var parser: HTTP1ResponseParser
  var isEndOfStream = false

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
