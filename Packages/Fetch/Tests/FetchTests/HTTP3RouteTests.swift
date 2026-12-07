import Synchronization
import Testing
import WebURL

@testable import Fetch

/// HTTP/3 is used where a response offered it, and given up for HTTP/2 when QUIC does not work.
@Suite(.timeLimit(.minutes(1))) struct HTTP3RouteTests {
  /// An HTTP/2 server whose responses offer `h3` on port 443.
  static func offeringServer() -> HTTP2TestServer {
    HTTP2TestServer { frame, server in
      guard case .headers(let streamID, _, _, _) = frame else { return [] }
      return [
        server.headers(
          streamID, [(":status", "200"), ("alt-svc", "h3=\":443\"; ma=60")], isEndStream: true)
      ]
    }
  }

  static func client(quic: FakeQUICConnector, http2Servers: [HTTP2TestServer]) -> HTTPClient {
    HTTPClient(
      http1: HTTP1Client(connector: ScriptedConnector([])),
      alpnConnector: FakeALPNConnector(
        http2Servers.map { NegotiatedTransport(transport: $0, isHTTP2: true) }),
      sessions: HTTP2Sessions(),
      http3: HTTP3Route(connector: quic, sessions: HTTP3Sessions(), altServices: AltServices())
    )
  }

  static let request = Request(url: WebURL("https://scripted.test/x")!)

  @Test func anOfferedH3IsUsedForTheNextRequest() async throws {
    let quic = FakeQUICConnector([HTTP3ConnectionTests.echoSession()])
    let client = Self.client(quic: quic, http2Servers: [Self.offeringServer()])
    #expect(quic.connectCount == 0)
    _ = try await client.send(Self.request)
    let response = try await client.send(Self.request)
    #expect(try await HTTP3ConnectionTests.text(response) == "/x")
    #expect(quic.connectCount == 1)
  }

  @Test func whenQUICFailsTheRequestGoesOverHTTP2AndQUICIsLeftAlone() async throws {
    let quic = FakeQUICConnector([])
    let client = Self.client(quic: quic, http2Servers: [Self.offeringServer()])
    _ = try await client.send(Self.request)
    #expect(try await client.send(Self.request).status == 200)
    #expect(try await client.send(Self.request).status == 200)
    #expect(quic.connectCount == 1)
  }

  /// The session a server's own script refers to, set once the session exists.
  final class SessionBox: Sendable {
    let session = Mutex<HTTP3TestSession?>(nil)
  }

  @Test func aRefusedRequestFallsBackToHTTP2() async throws {
    // The server answers the request by going away before it: GOAWAY 0 on its control stream,
    // then the request stream ends with nothing.
    let box = SessionBox()
    let refusing = HTTP3TestSession { _, stream in
      Task {
        let control = box.session.withLock { $0?.state.withLock { $0.serverStreams.first } }
        control?.deliver(HTTP3Frame.goAway(0).bytes)
        for _ in 0..<200 { await Task.yield() }
        stream.deliver([], isFinal: true)
      }
    }
    box.session.withLock { $0 = refusing }
    let quic = FakeQUICConnector([refusing])
    let client = Self.client(quic: quic, http2Servers: [Self.offeringServer()])
    _ = try await client.send(Self.request)
    #expect(try await client.send(Self.request).status == 200)
    #expect(quic.connectCount == 1)
  }
}
