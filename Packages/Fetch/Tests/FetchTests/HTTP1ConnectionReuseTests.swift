import Synchronization
import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// Persistent connections (RFC 9112 section 9.3): kept after a response, reused per endpoint,
/// and a request retried once when a reused connection turns out to be closed.
@Suite struct HTTP1ConnectionReuseTests {
  typealias Turn = ScriptedTransport.Turn

  static func respond(_ name: String) throws -> Turn { .respond(try HTTP1Feed.bytes(name)) }

  /// Sends `request` and reads its whole body.
  static func body(_ client: HTTP1Client, _ request: Request = HTTP1ClientTests.request())
    async
    throws -> String
  {
    let response = try await client.send(request)
    return String(decoding: try await response.body?.allBytes() ?? [], as: UTF8.self)
  }

  @Test func aPersistentConnectionCarriesTheNextRequest() async throws {
    let connector = ScriptedConnector([
      [try Self.respond("content-length"), try Self.respond("chunked")]
    ])
    let client = HTTP1Client(connector: connector)
    #expect(try await Self.body(client) == "hello")
    #expect(try await Self.body(client) == "hello, world!!!")
    #expect(connector.transports.count == 1)
    #expect(connector.transports[0].sent.count == 2)
  }

  /// HTTP-network fetch's forceNewConnection, as after a 421.
  @Test func aForcedNewConnectionIsNotReused() async throws {
    let connector = ScriptedConnector([
      [try Self.respond("content-length")], [try Self.respond("chunked")],
    ])
    let client = HTTP1Client(connector: connector)
    #expect(try await Self.body(client) == "hello")
    var request = HTTP1ClientTests.request()
    request.forcesNewConnection = true
    #expect(try await Self.body(client, request) == "hello, world!!!")
    #expect(connector.transports.count == 2)
  }

  @Test(arguments: ["connection-close", "close-delimited", "chunked-over-content-length"])
  func aConnectionTheResponseEndsIsNotReused(name: String) async throws {
    let connector = ScriptedConnector([
      [.respondThenClose(try HTTP1Feed.bytes(name))], [try Self.respond("content-length")],
    ])
    let client = HTTP1Client(connector: connector)
    _ = try await Self.body(client)
    #expect(try await Self.body(client) == "hello")
    #expect(connector.transports.count == 2)
    #expect(connector.transports[0].isClosedByClient)
  }

  @Test func aBodyLeftUnreadClosesItsConnection() async throws {
    let connector = ScriptedConnector([
      [try Self.respond("content-length")], [try Self.respond("content-length")],
    ])
    let client = HTTP1Client(connector: connector)
    _ = try await client.send(HTTP1ClientTests.request())
    #expect(try await Self.body(client) == "hello")
    #expect(connector.transports.count == 2)
  }

  /// A 204 or 304 has no body, but a server that says it has one may send it after the head,
  /// where the next response on the connection would read it as its own (wptserve's
  /// `status.py` does). The connection is closed rather than kept.
  @Test func aNoBodyResponseThatDeclaresContentClosesItsConnection() async throws {
    let connector = ScriptedConnector([
      [try Self.respond("no-content-declaring-content")], [try Self.respond("content-length")],
    ])
    let client = HTTP1Client(connector: connector)
    #expect(try await Self.body(client) == "")
    #expect(try await Self.body(client) == "hello")
    #expect(connector.transports.count == 2)
    #expect(connector.transports[0].sent.count == 1)
  }

  @Test func aReusedConnectionTheServerClosedIsRetriedOnce() async throws {
    let connector = ScriptedConnector([
      [try Self.respond("content-length"), .close], [try Self.respond("chunked")],
    ])
    let client = HTTP1Client(connector: connector)
    _ = try await Self.body(client)
    #expect(try await Self.body(client) == "hello, world!!!")
    #expect(connector.transports.count == 2)
    #expect(connector.transports[0].sent.count == 2)
  }

  @Test(arguments: [NetworkError.Kind.cancelled, .connectionLost, .other])
  func aReusedConnectionThatFailsTheWriteIsRetried(kind: NetworkError.Kind) async throws {
    let connector = ScriptedConnector([
      [try Self.respond("content-length"), .failSend(kind)], [try Self.respond("chunked")],
    ])
    let client = HTTP1Client(connector: connector)
    _ = try await Self.body(client)
    #expect(try await Self.body(client) == "hello, world!!!")
    #expect(connector.transports.count == 2)
  }

  @Test func aTimeoutOnAReusedConnectionIsNotRetried() async throws {
    let connector = ScriptedConnector([
      [try Self.respond("content-length"), .failSend(.timedOut)], [try Self.respond("chunked")],
    ])
    let client = HTTP1Client(connector: connector)
    _ = try await Self.body(client)
    let error = await #expect(throws: NetworkError.self) { try await Self.body(client) }
    #expect(error?.kind == .timedOut)
    #expect(connector.transports.count == 1)
  }

  @Test func theRetryIsOnlyOnce() async throws {
    let connector = ScriptedConnector([[try Self.respond("content-length"), .close], [.close]])
    let client = HTTP1Client(connector: connector)
    _ = try await Self.body(client)
    let error = await #expect(throws: NetworkError.self) { try await Self.body(client) }
    #expect(error?.kind == .connectionLost)
    #expect(connector.transports.count == 2)
  }

  @Test func aResponseCutShortOnAReusedConnectionIsNotRetried() async throws {
    let connector = ScriptedConnector([
      [
        try Self.respond("content-length"),
        .respondThenClose(try HTTP1Feed.bytes("truncated-head")),
      ]
    ])
    let client = HTTP1Client(connector: connector)
    _ = try await Self.body(client)
    await #expect(throws: NetworkError.self) { try await Self.body(client) }
    #expect(connector.transports.count == 1)
  }

  @Test func aRequestThatIsNotIdempotentGetsANewConnection() async throws {
    let connector = ScriptedConnector([
      [try Self.respond("content-length")], [try Self.respond("chunked")],
    ])
    let client = HTTP1Client(connector: connector)
    _ = try await Self.body(client)
    let post = HTTP1ClientTests.request(method: .post)
    #expect(try await Self.body(client, post) == "hello, world!!!")
    #expect(connector.transports.count == 2)
  }

  @Test func connectionsAreKeptPerEndpoint() async throws {
    let connector = ScriptedConnector([
      [try Self.respond("content-length")], [try Self.respond("content-length")],
    ])
    let client = HTTP1Client(connector: connector)
    _ = try await Self.body(client)
    let other = Request.navigation(to: WebURL("https://scripted.test/")!)
    _ = try await Self.body(client, other)
    #expect(connector.transports.count == 2)
  }

  @Test func idleConnectionsExpireAndAreLimited() throws {
    let now = Mutex(Duration.zero)
    let pool = HTTP1ConnectionPool(
      limits: .init(idlePerEndpoint: 1, idleTime: .seconds(30)), uptime: { now.withLock { $0 } })
    let endpoint = try HTTP1Endpoint(url: WebURL("http://scripted.test/")!)
    let first = ScriptedTransport(turns: [], pieceSize: 1)
    let second = ScriptedTransport(turns: [], pieceSize: 1)
    pool.put(first, for: endpoint)
    pool.put(second, for: endpoint)
    #expect(second.isClosedByClient)
    #expect(pool.idleCount(endpoint) == 1)
    now.withLock { $0 = .seconds(31) }
    #expect(pool.take(endpoint) == nil)
    #expect(first.isClosedByClient)
  }
}
