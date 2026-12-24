import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// `HTTPClient`: HTTP/2 for an `https` server that chooses `h2`, HTTP/1.1 otherwise, and a
/// refused request sent again on a new connection.
@Suite(.timeLimit(.minutes(1))) struct HTTPClientTests {
  static func client(alpn: FakeALPNConnector, http1: ScriptedConnector = ScriptedConnector([]))
    -> HTTPClient
  {
    HTTPClient(http1: HTTP1Client(connector: http1), alpnConnector: alpn, sessions: HTTP2Sessions())
  }

  static func request(_ url: String) -> Request {
    Request(url: WebURL(url)!)
  }

  @Test func anHTTP2ServerGetsEveryRequestOnOneConnection() async throws {
    let server = HTTP2ConnectionTests.echoServer()
    let alpn = FakeALPNConnector([NegotiatedTransport(transport: server, isHTTP2: true)])
    let client = Self.client(alpn: alpn)
    async let first = client.send(Self.request("https://scripted.test/a"))
    async let second = client.send(Self.request("https://scripted.test/b"))
    let bodies = try await [HTTP2ConnectionTests.body(first), HTTP2ConnectionTests.body(second)]
    #expect(bodies == ["/a", "/b"])
    #expect(alpn.connectCount == 1)
  }

  @Test func anHTTP1ServerIsRememberedAndKeepsItsFirstConnection() async throws {
    let response = ScriptedTransport.Turn.respond(try HTTP1Feed.bytes("content-length"))
    let probe = ScriptedTransport(turns: [response, response], pieceSize: 5)
    let alpn = FakeALPNConnector([NegotiatedTransport(transport: probe, isHTTP2: false)])
    let http1 = ScriptedConnector([])
    let client = Self.client(alpn: alpn, http1: http1)
    for _ in 0..<2 {
      let body = try await client.send(Self.request("https://scripted.test/")).body?.allBytes()
      #expect(String(decoding: body ?? [], as: UTF8.self) == "hello")
    }
    #expect(alpn.connectCount == 1)
    #expect(!probe.isClosedByClient)
    #expect(http1.transports.isEmpty)
  }

  @Test func plainHTTPNeverOffersHTTP2() async throws {
    let alpn = FakeALPNConnector([])
    let http1 = ScriptedConnector([[.respond(try HTTP1Feed.bytes("content-length"))]])
    _ = try await Self.client(alpn: alpn, http1: http1).send(Self.request("http://scripted.test/"))
    #expect(alpn.connectCount == 0)
  }

  @Test func aRefusedRequestIsSentAgainOnANewConnection() async throws {
    let refusing = HTTP2TestServer { frame, server in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      return [
        .goAway(lastStreamID: 0, code: .noError, debugData: []),
        server.headers(streamID, [(":status", "500")]),
      ]
    }
    let alpn = FakeALPNConnector([
      NegotiatedTransport(transport: refusing, isHTTP2: true),
      NegotiatedTransport(transport: HTTP2ConnectionTests.echoServer(), isHTTP2: true),
    ])
    let response = try await Self.client(alpn: alpn).send(
      Self.request("https://scripted.test/again"))
    #expect(try await HTTP2ConnectionTests.body(response) == "/again")
    #expect(alpn.connectCount == 2)
  }
}
