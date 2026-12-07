import HPACK
import QPACK
import Testing
import WebURL

@testable import Fetch

/// `HTTP3Connection` against a scripted server over in-memory QUIC streams: requests and
/// responses, the server's control stream and QPACK encoder stream, and the errors.
@Suite(.timeLimit(.minutes(1))) struct HTTP3ConnectionTests {
  static func request(_ path: String = "/") -> Request {
    var request = Request(url: WebURL("https://scripted.test\(path)")!)
    request.headerList.append(name: "User-Agent", value: "test")
    return request
  }

  static func connection(_ session: HTTP3TestSession) async throws -> HTTP3Connection {
    session.openServerStream(HTTP3TestSession.controlStream)
    let connection = HTTP3Connection(session: session)
    try await connection.start()
    return connection
  }

  static func echoSession() -> HTTP3TestSession {
    HTTP3TestSession { fields, stream in
      stream.deliver(
        HTTP3TestSession.response(
          [(":status", "200"), ("content-type", "text/plain")], body: fields[":path"] ?? ""),
        isFinal: true)
    }
  }

  static func text(_ response: Response) async throws -> String {
    String(decoding: try await response.body?.allBytes() ?? [], as: UTF8.self)
  }

  @Test func sendsTheRequestAndReadsTheResponse() async throws {
    let session = Self.echoSession()
    let connection = try await Self.connection(session)
    let response = try await connection.send(Self.request("/hello"))
    #expect(response.status == 200)
    #expect(response.headerList.get("Content-Type") == "text/plain")
    #expect(try await Self.text(response) == "/hello")
    let control = try #require(session.clientStream(type: 0x00))
    #expect(
      control.sent == [0x00]
        + HTTP3Frame.settings([
          HTTP3Setting(identifier: 1, value: 4_096), HTTP3Setting(identifier: 7, value: 16),
        ]).bytes)
    #expect(
      HTTP3TestSession.requestFields(session.clientStreams[2].sent)[":authority"] == "scripted.test"
    )
  }

  @Test func requestsGoOnTheirOwnStreams() async throws {
    let connection = try await Self.connection(Self.echoSession())
    async let first = connection.send(Self.request("/a"))
    async let second = connection.send(Self.request("/b"))
    #expect(try await [Self.text(first), Self.text(second)] == ["/a", "/b"])
  }

  @Test func aFieldSectionWaitsForTheEncoderStream() async throws {
    // Insert "x-entry: here" on the encoder stream, after the response that refers to it.
    let encoderStream = HTTP3TestSession(respond: { _, stream in
      // Required Insert Count 1 (encoded 2), Base 1; :status 200 from the static table, then
      // dynamic entry 0.
      let block: [UInt8] = [0x02, 0x00, 0xD9, 0x80]
      stream.deliver(HTTP3Frame.headers(block).bytes, isFinal: true)
    })
    let connection = try await Self.connection(encoderStream)
    let response = Task { try await connection.send(Self.request()) }
    for _ in 0..<500 { await Task.yield() }
    var insert: [UInt8] = [0x02, 0x3F, 0xBD, 0x01, 0x47]
    insert += Array("x-entry".utf8) + [0x04] + Array("here".utf8)
    encoderStream.openServerStream(insert)
    let head = try await response.value
    #expect(head.headerList.get("x-entry") == "here")
    let decoderStream = try #require(encoderStream.clientStream(type: 0x03))
    for _ in 0..<1_000 where decoderStream.sent.count < 3 { await Task.yield() }
    #expect(decoderStream.sent == [0x03, 0x01, 0x80])
  }

  @Test func aControlStreamWithoutSettingsFirstEndsTheConnection() async throws {
    let session = HTTP3TestSession()
    let connection = HTTP3Connection(session: session)
    session.openServerStream([0x00] + HTTP3Frame.goAway(0).bytes)
    try await connection.start()
    for _ in 0..<1_000 where session.closeCode == nil { await Task.yield() }
    #expect(session.closeCode == HTTP3Error.missingSettings)
    #expect(await connection.isUsable == false)
  }

  @Test func goAwayRefusesNewRequests() async throws {
    let session = Self.echoSession()
    let connection = try await Self.connection(session)
    session.state.withLock { $0.serverStreams[0] }.deliver(HTTP3Frame.goAway(0).bytes)
    for _ in 0..<1_000 {
      if await !connection.isUsable { break }
      await Task.yield()
    }
    await #expect { try await connection.send(Self.request()) } throws: {
      ($0 as? HTTP2StreamFailure)?.isRefused == true
    }
  }

  @Test func aMalformedResponseResetsItsStream() async throws {
    let session = HTTP3TestSession { _, stream in
      stream.deliver(
        HTTP3TestSession.response([(":status", "200"), ("Upper", "x")], body: ""), isFinal: true)
    }
    let connection = try await Self.connection(session)
    await #expect(throws: HTTP2StreamFailure.self) { try await connection.send(Self.request()) }
    #expect(session.clientStreams[2].resetCode == HTTP3Error.messageError)
    #expect(await connection.isUsable)
  }

  @Test func aBodyCutShortFails() async throws {
    let session = HTTP3TestSession { _, stream in
      // DATA that says 10 octets and carries 2.
      stream.deliver(
        HTTP3TestSession.response([(":status", "200")], body: "") + [0x00, 0x0A, 0x61, 0x62],
        isFinal: true)
    }
    let connection = try await Self.connection(session)
    let response = try await connection.send(Self.request())
    await #expect(throws: NetworkError.self) { _ = try await response.body?.allBytes() }
  }
}

/// Streams and frames of types this end does not know, which servers send on purpose (GREASE,
/// RFC 9114 section 9): the stream is refused, the frames skipped, and requests go on.
@Suite(.timeLimit(.minutes(1))) struct HTTP3GreaseTests {
  @Test func anUnknownStreamTypeIsResetAndTheRequestCompletes() async throws {
    let session = HTTP3ConnectionTests.echoSession()
    let connection = try await HTTP3ConnectionTests.connection(session)
    let grease = session.openServerStream(QUICVarint.encode(0x3E75_A716_06B0_CB57) + [1, 2, 3])
    let response = try await connection.send(HTTP3ConnectionTests.request("/after"))
    #expect(try await HTTP3ConnectionTests.text(response) == "/after")
    for _ in 0..<1_000 where grease.resetCode == nil { await Task.yield() }
    #expect(grease.resetCode == HTTP3Error.streamCreationError)
  }

  @Test func unknownFramesOnARequestStreamAreSkipped() async throws {
    let session = HTTP3TestSession { _, stream in
      let reserved =
        HTTP3Frame.unknown(type: 0x21).bytes + QUICVarint.encode(0x1F * 7 + 0x21) + [
          0x02, 0xAB, 0xCD,
        ]
      stream.deliver(
        reserved + HTTP3TestSession.response([(":status", "200")], body: "ok"), isFinal: true)
    }
    let connection = try await HTTP3ConnectionTests.connection(session)
    let response = try await connection.send(HTTP3ConnectionTests.request())
    #expect(try await HTTP3ConnectionTests.text(response) == "ok")
  }
}
