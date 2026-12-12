import Fetch
import Testing

@testable import HTTPCache

/// A stale stored response answers a validation that gets no response at all (RFC 9111
/// section 4.2.4), within its `stale-if-error` window if it has one (RFC 5861 section 4),
/// unless `must-revalidate` or `no-cache` forbids serving it stale.
@Suite struct StaleOnDisconnectTests {
  typealias Setup = PrivateCacheTests.Setup

  static func origin(_ cacheControl: String) -> Setup {
    Setup { _, number in
      number == 1
        ? TestOrigin.ok([("Cache-Control", cacheControl)], number: number)
        : .networkError(NetworkError(.connectionLost, "the server disconnected"))
    }
  }

  @Test func servesStale() async throws {
    let setup = Self.origin("max-age=1")
    _ = try await setup.body()
    setup.clock.advance(seconds: 300)
    #expect(try await setup.body() == "response 1")
  }

  @Test func staleIfErrorLimitsHowStale() async throws {
    let setup = Self.origin("max-age=1, stale-if-error=60")
    _ = try await setup.body()
    setup.clock.advance(seconds: 30)
    #expect(try await setup.body() == "response 1")
    setup.clock.advance(seconds: 60)
    #expect(try await setup.body() == "")
  }

  @Test(arguments: ["max-age=1, must-revalidate", "max-age=1, no-cache"])
  func aDirectiveForbidsIt(cacheControl: String) async throws {
    let setup = Self.origin(cacheControl)
    _ = try await setup.body()
    setup.clock.advance(seconds: 30)
    #expect(try await setup.body() == "")
  }
}
