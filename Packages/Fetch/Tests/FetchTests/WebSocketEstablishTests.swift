import Cookies
import Testing
import WebSecurity
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// Establishing a WebSocket connection through fetch, against a loopback server.
@Suite struct WebSocketEstablishTests {
  private static func client(_ port: UInt16) throws -> RequestClient {
    RequestClient(creationURL: try #require(WebURL("http://127.0.0.1:\(port)/page.html")))
  }

  private static func url(_ port: UInt16) throws -> WebURL {
    try #require(WebURL("ws://127.0.0.1:\(port)/echo"))
  }

  @Test func theHandshakeCarriesTheOriginAndCookiesAndStoresNewOnes() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let port = await server.start()
    let fetcher = Fetcher(network: FixtureNetwork(), cookieStore: InMemoryCookieStore())
    let client = try Self.client(port)
    let first = try await fetcher.establishWebSocketConnection(
      url: try Self.url(port), protocols: ["chat"], client: client)
    #expect(first.selectedProtocol == "chat")
    let second = try await fetcher.establishWebSocketConnection(
      url: try Self.url(port), protocols: [], client: client)
    try await second.send(.text("headers"))
    let event = await second.receive()
    #expect(event == .message(.text("cookie: session=1\norigin: http://127.0.0.1:\(port)")))
  }

  @Test func aBadPortIsBlocked() async throws {
    let fetcher = Fetcher(network: FixtureNetwork())
    let url = try #require(WebURL("ws://127.0.0.1:25/"))
    await #expect(throws: NetworkError.self) {
      _ = try await fetcher.establishWebSocketConnection(
        url: url, protocols: [], client: try Self.client(80))
    }
  }

  @Test func aConnectSourcePolicyBlocksTheConnection() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let port = await server.start()
    let page = try #require(WebURL("http://127.0.0.1:\(port)/page.html"))
    let cspList = CSPList(
      contentSecurityPolicy: ["connect-src 'none'"], contentSecurityPolicyReportOnly: [],
      responseURL: page)
    let client = RequestClient(creationURL: page, cspList: cspList)
    await #expect(throws: NetworkError.self) {
      _ = try await Fetcher(network: FixtureNetwork()).establishWebSocketConnection(
        url: try Self.url(port), protocols: [], client: client)
    }
  }
}
