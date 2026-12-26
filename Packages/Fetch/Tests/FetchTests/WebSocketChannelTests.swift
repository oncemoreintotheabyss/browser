import Testing
import WebURL

@testable import Fetch

/// A WebSocket connection over Network.framework, against a loopback server.
@Suite struct WebSocketChannelTests {
  private func open(
    _ server: WebSocketTestServer,
    protocols: [String] = [],
    headers: HeaderList = []
  ) async throws -> WebSocketChannel {
    let port = await server.start()
    let url = try #require(WebURL("ws://127.0.0.1:\(port)/echo"))
    return try await WebSocketChannel.open(
      url: url, protocols: protocols, headers: headers, timeout: .seconds(5))
  }

  @Test func aTextMessageIsEchoed() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let channel = try await open(server)
    try await channel.send(.text("hello"))
    #expect(await channel.receive() == .message(.text("hello")))
  }

  @Test func aBinaryMessageIsEchoed() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let channel = try await open(server)
    try await channel.send(.binary([0, 1, 255]))
    #expect(await channel.receive() == .message(.binary([0, 1, 255])))
  }

  @Test func theServersSubprotocolAndHeadersAreKept() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let channel = try await open(server, protocols: ["chat", "superchat"])
    #expect(channel.selectedProtocol == "chat")
    #expect(channel.responseHeaders.get("Set-Cookie") == "session=1")
  }

  @Test func theHandshakeSendsTheGivenHeaders() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let headers: HeaderList = [("Origin", "https://example.com"), ("Cookie", "a=b")]
    let channel = try await open(server, headers: headers)
    try await channel.send(.text("headers"))
    let event = await channel.receive()
    #expect(event == .message(.text("cookie: a=b\norigin: https://example.com")))
  }

  @Test func aRefusedHandshakeIsANetworkError() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    await #expect(throws: NetworkError.self) {
      _ = try await open(server, protocols: ["reject"])
    }
  }

  @Test func theServerClosesWithACodeAndReason() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let channel = try await open(server)
    try await channel.send(.text("close"))
    let closed = WebSocketChannelEvent.closed(code: 4000, reason: "bye", wasClean: true)
    let first = await channel.receive()
    #expect(first == closed)
    #expect(await channel.receive() == first)
  }

  @Test func theClientsCloseIsAnswered() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let channel = try await open(server)
    await channel.close(code: 3000, reason: "done")
    let event = await channel.receive()
    #expect(event == .closed(code: 3000, reason: "done", wasClean: true))
  }
}
