import Testing

@testable import Fetch

/// A connection opened outside the pool, such as one whose server chose `http/1.1` by ALPN,
/// joins it as an idle connection when the endpoint has room for one more.
@Suite struct HTTP1ConnectionAdoptionTests {
  @Test func anAdoptedConnectionIsIdleAndCountsAsOpen() throws {
    let pool = HTTP1ConnectionPool()
    let endpoint = try HTTP1ConnectionLimitTests.endpoint()
    let transport = ScriptedTransport(turns: [], pieceSize: 5)

    pool.adopt(transport, for: endpoint)

    #expect(pool.idleCount(endpoint) == 1)
    #expect(pool.openCount(endpoint) == 1)
    #expect(!transport.isClosedByClient)
  }

  @Test func closingAnAdoptedConnectionGivesItsSlotBack() throws {
    let pool = HTTP1ConnectionPool()
    let endpoint = try HTTP1ConnectionLimitTests.endpoint()
    pool.adopt(ScriptedTransport(turns: [], pieceSize: 5), for: endpoint)

    pool.take(endpoint)?.close()

    #expect(pool.openCount(endpoint) == 0)
  }

  @Test func aFullEndpointClosesTheConnectionInstead() async throws {
    let connector = ScriptedConnector([[]])
    let pool = HTTP1ConnectionPool(limits: .init(openPerEndpoint: 1))
    let endpoint = try HTTP1ConnectionLimitTests.endpoint()
    let inUse = try await pool.open(endpoint, with: connector)
    let transport = ScriptedTransport(turns: [], pieceSize: 5)

    pool.adopt(transport, for: endpoint)

    #expect(transport.isClosedByClient)
    #expect(pool.openCount(endpoint) == 1)
    inUse.close()
  }
}
