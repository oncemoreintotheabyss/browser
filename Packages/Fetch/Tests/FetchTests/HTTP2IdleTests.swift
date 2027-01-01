import Testing

@testable import Fetch

/// An HTTP/2 connection with no stream open is closed once it has been so for its idle time.
@Suite(.timeLimit(.minutes(1))) struct HTTP2IdleTests {
  private let clock = ManualUptime()

  private func connection(_ server: HTTP2TestServer) async -> HTTP2Connection {
    let connection = HTTP2Connection(
      transport: server, uptime: clock.uptime, idleTime: .seconds(170))
    await connection.start()
    return connection
  }

  @Test func anIdleConnectionSaysGoAwayAndCloses() async throws {
    let server = HTTP2ConnectionTests.echoServer()
    let connection = await connection(server)
    let response = try await connection.send(HTTP2ConnectionTests.request("/a"))
    #expect(try await HTTP2ConnectionTests.body(response) == "/a")
    clock.move(to: .seconds(170))
    await Self.isClosed(server)
    #expect(server.received.last == .goAway(lastStreamID: 0, code: .noError, debugData: []))
    #expect(await !connection.isUsable)
  }

  @Test func aConnectionNoRequestUsedClosesToo() async throws {
    let server = HTTP2TestServer()
    let connection = await connection(server)
    clock.move(to: .seconds(170))
    await Self.isClosed(server)
    #expect(await !connection.isUsable)
  }

  @Test func theTimeCountsFromTheLastStreamsEnd() async throws {
    let server = HTTP2ConnectionTests.echoServer()
    let connection = await connection(server)
    clock.move(to: .seconds(100))
    let response = try await connection.send(HTTP2ConnectionTests.request("/a"))
    _ = try await HTTP2ConnectionTests.body(response)
    clock.move(to: .seconds(200))
    #expect(await connection.closeIfIdle() == .seconds(270))
    #expect(await connection.isUsable)
    clock.move(to: .seconds(270))
    await Self.isClosed(server)
  }

  @Test func aConnectionWithAnOpenStreamStaysOpen() async throws {
    let server = HTTP2TestServer { frame, server in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      return [server.headers(streamID, [(":status", "200")])]
    }
    let connection = await connection(server)
    let response = try await connection.send(HTTP2ConnectionTests.request("/slow"))
    clock.move(to: .seconds(1_000))
    #expect(await connection.closeIfIdle() == nil)
    #expect(await connection.isUsable)
    server.push([
      .data(streamID: 1, data: [0x61], isEndStream: true, flowControlledLength: 1)
    ])
    #expect(try await HTTP2ConnectionTests.body(response) == "a")
    clock.move(to: .seconds(1_170))
    await Self.isClosed(server)
  }

  /// Returns once the client has closed the connection; the suite's time limit fails one it
  /// never closes.
  private static func isClosed(_ server: HTTP2TestServer) async {
    while !server.state.withLock({ $0.isClosed }), !Task.isCancelled { await Task.yield() }
  }
}
