import Testing

@testable import Fetch

/// A server must stay within the receive windows this end offers (RFC 9113 section 6.9.1):
/// past a stream's window is an error of that stream, past the connection's an error of the
/// connection. Reading a body opens them again.
@Suite(.timeLimit(.minutes(1))) struct HTTP2FlowControlTests {
  static func connection(_ server: HTTP2TestServer, streamWindow: Int) async -> HTTP2Connection {
    let connection = HTTP2Connection(
      transport: server, localStreamWindow: streamWindow,
      localConnectionWindow: HTTP2Connection.defaultWindow)
    await connection.start()
    return connection
  }

  static func data(_ streamID: UInt32, _ count: Int) -> HTTP2Frame {
    .data(
      streamID: streamID, data: [UInt8](repeating: 0, count: count), isEndStream: false,
      flowControlledLength: count)
  }

  @Test func dataPastAStreamsWindowResetsTheStream() async throws {
    let server = HTTP2TestServer { frame, server in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      return [
        server.headers(streamID, [(":status", "200")]), Self.data(streamID, 1_000),
        Self.data(streamID, 1),
      ]
    }
    let connection = await Self.connection(server, streamWindow: 1_000)
    let response = try await connection.send(HTTP2ConnectionTests.request())
    await #expect(throws: NetworkError.self) { _ = try await response.body?.allBytes() }
    #expect(server.received.contains(.resetStream(streamID: 1, code: .flowControlError)))
    #expect(await connection.isUsable)
  }

  @Test func dataPastTheConnectionsWindowEndsTheConnection() async throws {
    let server = HTTP2TestServer { frame, server in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      // 40,000 octets a stream in frames within the 16,384-octet frame size: two streams pass
      // the connection window of 65,535.
      return [server.headers(streamID, [(":status", "200")])]
        + (0..<4).map { _ in Self.data(streamID, 10_000) }
    }
    let connection = await Self.connection(server, streamWindow: 65_535)
    _ = try await connection.send(HTTP2ConnectionTests.request("/a"))
    _ = try? await connection.send(HTTP2ConnectionTests.request("/b"))
    await HTTP2ConnectionTests.waitUntil {
      server.received.contains { if case .goAway = $0 { true } else { false } }
    }
    #expect(
      server.received.contains(.goAway(lastStreamID: 0, code: .flowControlError, debugData: [])))
    #expect(await connection.isUsable == false)
  }

  @Test func readingTheBodyOpensTheWindowAgain() async throws {
    let server = HTTP2TestServer()
    let connection = await Self.connection(server, streamWindow: 1_000)
    let response = Task { try await connection.send(HTTP2ConnectionTests.request()) }
    await HTTP2ConnectionTests.waitUntil { server.state.withLock { $0.requests.count } == 1 }
    server.push([server.headers(1, [(":status", "200")]), Self.data(1, 1_000)])
    guard case .stream(let stream) = try await response.value.body else {
      Issue.record("the body is not a stream")
      return
    }
    var pieces = stream.makeAsyncIterator()
    _ = try await pieces.next()
    await HTTP2ConnectionTests.waitUntil {
      server.received.contains(.windowUpdate(streamID: 1, increment: 1_000))
    }
    server.push([
      Self.data(1, 1_000), .data(streamID: 1, data: [], isEndStream: true, flowControlledLength: 0),
    ])
    #expect(try await pieces.next()?.count == 1_000)
    #expect(try await pieces.next() == nil)
  }
}
