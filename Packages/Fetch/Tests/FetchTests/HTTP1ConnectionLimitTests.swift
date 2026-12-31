import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// The pool's cap on connections open to one endpoint: a request that needs another waits,
/// in order, for one to close, and gives up when its task is cancelled.
@Suite struct HTTP1ConnectionLimitTests {
  typealias Turn = ScriptedTransport.Turn

  static func endpoint() throws -> HTTP1Endpoint {
    try HTTP1Endpoint(url: WebURL("http://scripted.test/")!)
  }

  static func respond() throws -> Turn { .respond(try HTTP1Feed.bytes("content-length")) }

  static func client(_ connector: ScriptedConnector, open: Int) -> HTTP1Client {
    HTTP1Client(
      connector: connector, pool: HTTP1ConnectionPool(limits: .init(openPerEndpoint: open)))
  }

  /// Yields until `count` requests wait for a connection to the endpoint.
  static func waitUntil(_ pool: HTTP1ConnectionPool, waiting count: Int) async throws {
    let endpoint = try endpoint()
    for _ in 0..<10_000 where pool.waitingCount(endpoint) != count {
      await Task.yield()
    }
  }

  @Test func aRequestBeyondTheLimitWaitsForAConnectionToClose() async throws {
    let connector = ScriptedConnector([
      [try Self.respond()], [try Self.respond()], [try Self.respond()],
    ])
    let client = Self.client(connector, open: 2)
    let first = try await client.send(HTTP1ClientTests.request())
    let second = try await client.send(HTTP1ClientTests.request())
    let third = Task { try await HTTP1ConnectionReuseTests.body(client) }
    try await Self.waitUntil(client.pool, waiting: 1)
    #expect(connector.transports.count == 2)
    _ = try await first.body?.allBytes()
    #expect(try await third.value == "hello")
    #expect(connector.transports.count == 3)
    #expect(connector.transports[0].isClosedByClient)
    _ = second
  }

  @Test func aCancelledWaiterGivesUpWithoutTakingASlot() async throws {
    let connector = ScriptedConnector([[try Self.respond()]])
    let client = Self.client(connector, open: 1)
    let first = try await client.send(HTTP1ClientTests.request())
    let waiting = Task { try await client.send(HTTP1ClientTests.request()) }
    try await Self.waitUntil(client.pool, waiting: 1)
    waiting.cancel()
    await #expect(throws: NetworkError(.cancelled, "cancelled while waiting to connect")) {
      try await waiting.value
    }
    #expect(client.pool.waitingCount(try Self.endpoint()) == 0)
    _ = try await first.body?.allBytes()
    #expect(client.pool.idleCount(try Self.endpoint()) == 1)
    #expect(client.pool.openCount(try Self.endpoint()) == 1)
  }

  @Test func theLimitIsPerEndpoint() async throws {
    let connector = ScriptedConnector([[try Self.respond()], [try Self.respond()]])
    let client = Self.client(connector, open: 1)
    let first = try await client.send(HTTP1ClientTests.request())
    var other = HTTP1ClientTests.request()
    other.currentURL = WebURL("http://other.test/")!
    #expect(try await HTTP1ConnectionReuseTests.body(client, other) == "hello")
    _ = first
  }

  @Test func aNewConnectionClosesAnIdleOneToMakeRoom() async throws {
    let connector = ScriptedConnector([[try Self.respond()], [try Self.respond()]])
    let client = Self.client(connector, open: 1)
    #expect(try await HTTP1ConnectionReuseTests.body(client) == "hello")
    #expect(client.pool.idleCount(try Self.endpoint()) == 1)
    let post = HTTP1ClientTests.request(method: .post)
    #expect(try await HTTP1ConnectionReuseTests.body(client, post) == "hello")
    #expect(connector.transports.count == 2)
    #expect(connector.transports[0].isClosedByClient)
  }

  @Test func aPoolNoOneHoldsClosesItsIdleConnections() async throws {
    let connector = ScriptedConnector([[try Self.respond()]])
    var client: HTTP1Client? = Self.client(connector, open: 1)
    weak let pool = client?.pool
    _ = try await client?.send(HTTP1ClientTests.request()).body?.allBytes()
    #expect(pool?.idleCount(try Self.endpoint()) == 1)
    client = nil
    #expect(pool == nil)
    #expect(connector.transports[0].isClosedByClient)
  }

  @Test func aFailedConnectGivesItsSlotBack() async throws {
    let connector = ScriptedConnector([])
    let client = Self.client(connector, open: 1)
    _ = try? await client.send(HTTP1ClientTests.request())
    #expect(client.pool.openCount(try Self.endpoint()) == 0)
  }
}
