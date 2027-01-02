import Network
import Testing
import WebURL

@testable import Fetch

/// WebSocket connections to wptserve by its host names, which no name server knows (#3300).
@Suite struct TestServerWebSocketTests {
  /// The `Host` a server sees from a connection to `scheme`, on a name of wptserve's.
  private func host(_ scheme: String, tls: NWProtocolTLS.Options?) async throws -> String {
    let server = try WebSocketTestServer(tls: tls)
    defer { server.stop() }
    let port = await server.start()
    let network = NetworkFrameworkHTTP(
      timeout: .seconds(5), testServer: try WPTCertificate.access())
    let channel = try await Fetcher(network: network).establishWebSocketConnection(
      url: try #require(WebURL("\(scheme)://www1.web-platform.test:\(port)/")), protocols: [],
      client: nil)
    try await channel.send(.text("host"))
    guard case .message(.text(let host)) = await channel.receive() else { return "" }
    return host.replacing(":\(port)", with: "")
  }

  @Test func aConnectionGoesToTheServerUnderItsOwnName() async throws {
    #expect(try await host("ws", tls: nil) == "www1.web-platform.test")
  }

  @Test func aSecureConnectionTrustsTheServersCertificate() async throws {
    let tls = try WPTCertificate.serverOptions()
    #expect(try await host("wss", tls: tls) == "www1.web-platform.test")
  }
}
