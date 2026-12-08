import HPACK
import Testing
import WebURL

@testable import Fetch

/// `HTTP2Connection` against a scripted server: requests on streams, many at once, the
/// server's limits, flow control both ways, and the errors that end a stream or the connection.
@Suite(.timeLimit(.minutes(1))) struct HTTP2ConnectionTests {
  static func request(_ path: String = "/", method: Method = .get, body: [UInt8]? = nil) -> Request
  {
    var request = Request(url: WebURL("https://scripted.test\(path)")!)
    request.method = method
    request.body = body
    request.headerList.append(name: "User-Agent", value: "test")
    request.headerList.append(name: "Connection", value: "keep-alive")
    return request
  }

  static func connection(_ server: HTTP2TestServer) async -> HTTP2Connection {
    let connection = HTTP2Connection(transport: server)
    await connection.start()
    return connection
  }

  static func body(_ response: Response) async throws -> String {
    String(decoding: try await response.body?.allBytes() ?? [], as: UTF8.self)
  }

  /// Yields until `condition` holds, or gives up.
  static func waitUntil(_ condition: () -> Bool) async {
    for _ in 0..<10_000 where !condition() { await Task.yield() }
  }

  /// A server that answers every request with 200 and its path as the body.
  static func echoServer() -> HTTP2TestServer {
    HTTP2TestServer { frame, server in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      let path = server.request(on: streamID)[":path"] ?? ""
      return [
        server.headers(streamID, [(":status", "200"), ("content-type", "text/plain")]),
        .data(
          streamID: streamID, data: Array(path.utf8), isEndStream: true,
          flowControlledLength: path.utf8.count),
      ]
    }
  }

  @Test func sendsTheRequestAndReadsTheResponse() async throws {
    let server = Self.echoServer()
    let connection = await Self.connection(server)
    let response = try await connection.send(Self.request("/hello?x=1"))
    #expect(response.status == 200)
    #expect(response.headerList.get("Content-Type") == "text/plain")
    #expect(try await Self.body(response) == "/hello?x=1")
    let sent = server.request(on: 1)
    #expect(sent[":method"] == "GET")
    #expect(sent[":scheme"] == "https")
    #expect(sent[":authority"] == "scripted.test")
    #expect(sent["user-agent"] == "test")
    #expect(sent["connection"] == nil)
    #expect(
      server.received.first
        == .settings([HTTP2Setting(.enablePush, 0), HTTP2Setting(.initialWindowSize, 1 << 20)]))
  }

  @Test func requestsShareTheConnectionOnTheirOwnStreams() async throws {
    let server = Self.echoServer()
    let connection = await Self.connection(server)
    async let first = connection.send(Self.request("/a"))
    async let second = connection.send(Self.request("/b"))
    let bodies = try await [Self.body(first), Self.body(second)]
    #expect(bodies == ["/a", "/b"])
    #expect(Set(server.state.withLock { $0.requests.keys }) == [1, 3])
  }

  @Test func answersSettingsAndPing() async throws {
    let server = HTTP2TestServer()
    _ = await Self.connection(server)
    server.push([
      .settings([HTTP2Setting(.maxFrameSize, 20_000)]),
      .ping(opaqueData: [1, 2, 3, 4, 5, 6, 7, 8], isAcknowledgement: false),
    ])
    await Self.waitUntil { server.received.count >= 4 }
    #expect(server.received.contains(.settingsAcknowledgement))
    #expect(
      server.received.contains(
        .ping(opaqueData: [1, 2, 3, 4, 5, 6, 7, 8], isAcknowledgement: true)))
  }

  @Test func waitsForTheServersLimitOnStreams() async throws {
    let server = HTTP2TestServer()
    let connection = await Self.connection(server)
    server.push([.settings([HTTP2Setting(.maxConcurrentStreams, 1)])])
    await Self.waitUntil { server.received.contains(.settingsAcknowledgement) }
    let first = Task { try await connection.send(Self.request("/a")) }
    await Self.waitUntil { server.state.withLock { $0.requests.count } == 1 }
    let second = Task { try await connection.send(Self.request("/b")) }
    for _ in 0..<200 { await Task.yield() }
    #expect(server.state.withLock { $0.requests.count } == 1)
    server.push([server.headers(1, [(":status", "204")], isEndStream: true)])
    _ = try await first.value
    await Self.waitUntil { server.state.withLock { $0.requests.count } == 2 }
    server.push([server.headers(3, [(":status", "204")], isEndStream: true)])
    #expect(try await second.value.status == 204)
  }

  @Test func sendsABodyAsTheWindowsAllow() async throws {
    let server = HTTP2TestServer()
    let connection = await Self.connection(server)
    let body = [UInt8](repeating: 7, count: 70_000)
    let response = Task {
      try await connection.send(Self.request("/upload", method: .post, body: body))
    }
    let sentData = {
      server.received.reduce(0) { total, frame in
        if case .data(_, let data, _, _) = frame { return total + data.count }
        return total
      }
    }
    await Self.waitUntil { sentData() == 65_535 }
    for _ in 0..<200 { await Task.yield() }
    #expect(sentData() == 65_535)
    server.push([
      .windowUpdate(streamID: 0, increment: 10_000), .windowUpdate(streamID: 1, increment: 10_000),
    ])
    await Self.waitUntil { sentData() == 70_000 }
    #expect(
      server.received.last
        == .data(
          streamID: 1, data: [UInt8](repeating: 7, count: 4_465), isEndStream: true,
          flowControlledLength: 4_465))
    server.push([server.headers(1, [(":status", "201")], isEndStream: true)])
    #expect(try await response.value.status == 201)
  }

  @Test func opensTheWindowsOnlyAsTheBodyIsRead() async throws {
    let server = HTTP2TestServer()
    let connection = await Self.connection(server)
    let response = Task { try await connection.send(Self.request()) }
    await Self.waitUntil { server.state.withLock { $0.requests.count } == 1 }
    let piece = [UInt8](repeating: 1, count: 16_384)
    server.push([server.headers(1, [(":status", "200")])])
    server.push(
      (0..<20).map { _ in
        .data(streamID: 1, data: piece, isEndStream: false, flowControlledLength: piece.count)
      })
    let head = try await response.value
    for _ in 0..<200 { await Task.yield() }
    let updates = {
      server.received.filter { if case .windowUpdate(1, _) = $0 { true } else { false } }
    }
    #expect(updates().isEmpty)
    guard case .stream(let stream) = head.body else {
      Issue.record("the body is not a stream")
      return
    }
    var pieces = stream.makeAsyncIterator()
    for _ in 0..<16 { _ = try await pieces.next() }
    await Self.waitUntil { !updates().isEmpty }
    #expect(updates() == [.windowUpdate(streamID: 1, increment: 262_144)])
    server.push([.data(streamID: 1, data: [], isEndStream: true, flowControlledLength: 0)])
    var rest = 0
    while let bytes = try await pieces.next() { rest += bytes.count }
    #expect(rest == 4 * 16_384)
  }

  @Test func skipsInterimResponses() async throws {
    let server = HTTP2TestServer { frame, server in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      return [
        server.headers(streamID, [(":status", "103"), ("link", "</a.css>")]),
        server.headers(streamID, [(":status", "200")], isEndStream: true),
      ]
    }
    let connection = await Self.connection(server)
    let response = try await connection.send(Self.request())
    #expect(response.status == 200)
    #expect(try await Self.body(response).isEmpty)
  }

  @Test func aRefusedStreamMaySafelyBeRetried() async throws {
    let server = HTTP2TestServer { frame, _ in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      return [.resetStream(streamID: streamID, code: .refusedStream)]
    }
    let connection = await Self.connection(server)
    await #expect { try await connection.send(Self.request()) } throws: { error in
      (error as? HTTP2StreamFailure)?.isRefused == true
    }
  }

  @Test func goAwayRefusesTheStreamsItLeavesOut() async throws {
    let server = HTTP2TestServer()
    let connection = await Self.connection(server)
    let first = Task { try await connection.send(Self.request("/a")) }
    // The first request takes stream 1 before the second starts.
    await Self.waitUntil { server.state.withLock { $0.requests.count } == 1 }
    let second = Task { try await connection.send(Self.request("/b")) }
    await Self.waitUntil { server.state.withLock { $0.requests.count } == 2 }
    server.push([.goAway(lastStreamID: 1, code: .noError, debugData: [])])
    await #expect { try await second.value } throws: {
      ($0 as? HTTP2StreamFailure)?.isRefused == true
    }
    #expect(await connection.isUsable == false)
    server.push([server.headers(1, [(":status", "200")], isEndStream: true)])
    #expect(try await first.value.status == 200)
  }

  @Test func aMalformedResponseResetsItsStream() async throws {
    let server = HTTP2TestServer { frame, server in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      return [server.headers(streamID, [(":status", "200"), ("Content-Type", "text/plain")])]
    }
    let connection = await Self.connection(server)
    await #expect(throws: HTTP2StreamFailure.self) { try await connection.send(Self.request()) }
    await Self.waitUntil {
      server.received.contains(.resetStream(streamID: 1, code: .protocolError))
    }
    #expect(server.received.contains(.resetStream(streamID: 1, code: .protocolError)))
    #expect(await connection.isUsable)
  }

  @Test func aBlockThatDoesNotDecodeEndsTheConnection() async throws {
    let server = HTTP2TestServer { frame, _ in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      return [.headers(streamID: streamID, fragment: [0xBF], isEndStream: true, isEndHeaders: true)]
    }
    let connection = await Self.connection(server)
    await #expect(throws: HTTP2StreamFailure.self) { try await connection.send(Self.request()) }
    await Self.waitUntil {
      server.received.contains { if case .goAway = $0 { true } else { false } }
    }
    #expect(
      server.received.contains(.goAway(lastStreamID: 0, code: .compressionError, debugData: [])))
    #expect(await connection.isUsable == false)
  }

  @Test func aBodyCutShortByTheConnectionFails() async throws {
    let server = HTTP2TestServer { frame, server in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      return [
        server.headers(streamID, [(":status", "200")]),
        .data(streamID: streamID, data: [1, 2], isEndStream: false, flowControlledLength: 2),
      ]
    }
    let connection = await Self.connection(server)
    let response = try await connection.send(Self.request())
    server.closeFromServer()
    await #expect(throws: NetworkError.self) { _ = try await response.body?.allBytes() }
  }
}
