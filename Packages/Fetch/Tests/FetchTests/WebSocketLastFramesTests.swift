import Testing
import WebURL

@testable import Fetch

/// What a WebSocket connection gives its reader of the frames a server sent just before the
/// connection ended, which Network.framework hands on together with the error of its end.
@Suite struct WebSocketLastFramesTests {
  /// A Close frame with the code 4000 and the reason "bye".
  private static let close: [UInt8] = [0x88, 5, 0x0F, 0xA0] + Array("bye".utf8)

  private func open(_ server: FrameTestServer) async throws -> WebSocketChannel {
    let port = await server.start()
    let url = try #require(WebURL("ws://127.0.0.1:\(port)/"))
    return try await WebSocketChannel.open(
      url: url, protocols: [], headers: [], timeout: .seconds(5))
  }

  @Test(
    arguments: [
      ([0x81, 0], .text("")),
      ([0x82, 0], .binary([])),
      ([0x81, 2, 0x68, 0x69], .text("hi")),
    ] as [([UInt8], WebSocketPayload)])
  func aMessageAndCloseAreBothKept(frame: [UInt8], payload: WebSocketPayload) async throws {
    let server = try FrameTestServer(frames: frame + Self.close)
    defer { server.stop() }
    let channel = try await open(server)
    try await Task.sleep(for: .milliseconds(50))
    #expect(await channel.receive() == .message(payload))
    #expect(await channel.receive() == .closed(code: 4000, reason: "bye", wasClean: true))
  }

  @Test(arguments: [[], [0x81, 0]] as [[UInt8]])
  func aConnectionThatEndsWithoutACloseFrameIsNotClean(frames: [UInt8]) async throws {
    let server = try FrameTestServer(frames: frames, endsAtOnce: true)
    defer { server.stop() }
    let channel = try await open(server)
    try await Task.sleep(for: .milliseconds(50))
    if !frames.isEmpty { #expect(await channel.receive() == .message(.text(""))) }
    #expect(await channel.receive() == .closed(code: 1006, reason: "", wasClean: false))
  }

  @Test func aFrameCutShortInItsHeaderIsNoMessage() async throws {
    let server = try FrameTestServer(frames: [0x81], endsAtOnce: true)
    defer { server.stop() }
    let channel = try await open(server)
    try await Task.sleep(for: .milliseconds(50))
    #expect(await channel.receive() == .closed(code: 1006, reason: "", wasClean: false))
  }

  @Test func aConnectionResetWithoutAFrameIsNotClean() async throws {
    let server = try FrameTestServer(frames: [], endsAtOnce: true, resets: true)
    defer { server.stop() }
    let channel = try await open(server)
    #expect(await channel.receive() == .closed(code: 1006, reason: "", wasClean: false))
  }
}
