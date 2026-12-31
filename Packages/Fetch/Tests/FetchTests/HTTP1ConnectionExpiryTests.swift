import FetchTestSupport
import Testing
import WebURL

@testable import Fetch

/// Idle connections are closed when their idle time passes, though no request to their
/// endpoint comes.
@Suite(.timeLimit(.minutes(1)))
struct HTTP1ConnectionExpiryTests {
  private let clock = ManualUptime()
  private let endpoint: HTTP1Endpoint
  private let pool: HTTP1ConnectionPool

  init() throws {
    endpoint = try HTTP1Endpoint(url: WebURL("http://scripted.test/")!)
    pool = HTTP1ConnectionPool(limits: .init(idleTime: .seconds(30)), uptime: clock.uptime)
  }

  @Test func anIdleConnectionIsClosedWhenItsTimePasses() async throws {
    let connection = ScriptedTransport(turns: [], pieceSize: 1)
    pool.put(connection, for: endpoint)
    clock.move(to: .seconds(30))
    await Self.isClosed(connection)
    #expect(pool.idleCount(endpoint) == 0)
  }

  @Test func eachIdleConnectionIsClosedAtItsOwnTime() async throws {
    let first = ScriptedTransport(turns: [], pieceSize: 1)
    let second = ScriptedTransport(turns: [], pieceSize: 1)
    pool.put(first, for: endpoint)
    clock.move(to: .seconds(10))
    pool.put(second, for: try HTTP1Endpoint(url: WebURL("http://other.test/")!))
    clock.move(to: .seconds(30))
    await Self.isClosed(first)
    #expect(!second.isClosedByClient)
    clock.move(to: .seconds(40))
    await Self.isClosed(second)
  }

  @Test func aConnectionInUseIsNotClosedAndTheNextIdleOneIs() async throws {
    let used = ScriptedTransport(turns: [], pieceSize: 1)
    let next = ScriptedTransport(turns: [], pieceSize: 1)
    pool.put(used, for: endpoint)
    #expect(pool.take(endpoint) != nil)
    clock.move(to: .seconds(30))
    pool.put(next, for: endpoint)
    clock.move(to: .seconds(60))
    await Self.isClosed(next)
    #expect(!used.isClosedByClient)
  }

  /// Returns once the pool has closed `connection`; the suite's time limit fails one it never
  /// closes.
  private static func isClosed(_ connection: ScriptedTransport) async {
    while !connection.isClosedByClient, !Task.isCancelled { await Task.yield() }
  }
}
