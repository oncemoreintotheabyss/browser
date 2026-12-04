/// Reads a response's body from its connection only as fast as the body is read: each piece
/// asked for waits on the connection only when the parser has nothing in hand. Bytes the
/// reader has not asked for stay in the system's socket buffer, and TCP's flow control slows
/// the server: that is the backpressure Fetch's "suspend" and "resume" stand for.
///
/// When the body ends, the connection is released, reusable or not; when the reader is
/// dropped before then, or fails, the connection is closed.
///
/// https://fetch.spec.whatwg.org/#concept-http-network-fetch
actor HTTP1BodyReader {
  private let transport: any HTTP1Transport
  private var parser: HTTP1ResponseParser
  private var pending: [UInt8]?
  private var isEndOfStream = false
  private var isDone = false
  private let release: @Sendable (_ transport: any HTTP1Transport, _ isReusable: Bool) -> Void

  /// `pending` is body bytes the parser has already handed out; `isEndOfStream`, whether the
  /// server has already closed the connection.
  init(
    transport: any HTTP1Transport,
    parser: HTTP1ResponseParser,
    pending: [UInt8]?,
    isEndOfStream: Bool,
    release: @escaping @Sendable (_ transport: any HTTP1Transport, _ isReusable: Bool) -> Void
  ) {
    self.transport = transport
    self.parser = parser
    self.pending = pending
    self.isEndOfStream = isEndOfStream
    self.release = release
  }

  deinit {
    if !isDone { transport.close() }
  }

  /// A stream of the body, read on demand.
  nonisolated var stream: AsyncThrowingStream<[UInt8], any Error> {
    AsyncThrowingStream { try await self.next() }
  }

  /// The next body bytes, never empty, or `nil` at the end of the body.
  func next() async throws(NetworkError) -> [UInt8]? {
    if let bytes = pending {
      pending = nil
      return bytes
    }
    while !isDone {
      if let event = try nextEvent() {
        switch event {
        case .body(let bytes): return bytes
        case .end, .head: end(isReusable: parser.isPersistent && parser.unreadByteCount == 0)
        }
        continue
      }
      try await receive()
    }
    return nil
  }

  private func nextEvent() throws(NetworkError) -> HTTP1ResponseParser.Event? {
    do {
      return try parser.next(isEndOfStream: isEndOfStream)
    } catch {
      end(isReusable: false)
      throw error.networkError
    }
  }

  private func receive() async throws(NetworkError) {
    guard !isEndOfStream else {
      end(isReusable: false)
      throw NetworkError(.connectionLost, "the connection closed early")
    }
    do {
      if let bytes = try await transport.receive() {
        parser.append(bytes)
      } else {
        isEndOfStream = true
      }
    } catch {
      end(isReusable: false)
      throw error
    }
  }

  private func end(isReusable: Bool) {
    isDone = true
    release(transport, isReusable)
  }
}
