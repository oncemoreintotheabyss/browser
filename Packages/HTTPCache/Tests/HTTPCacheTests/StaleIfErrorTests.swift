import Fetch
import Testing

@testable import HTTPCache

/// `stale-if-error` (RFC 5861 section 4): a stale stored response answers a 5xx within its
/// window, unless `must-revalidate` forbids serving it stale.
@Suite struct StaleIfErrorTests {
  typealias Setup = PrivateCacheTests.Setup

  static func origin(_ cacheControl: String) -> Setup {
    Setup { _, number in
      number == 1
        ? TestOrigin.ok([("Cache-Control", cacheControl)], number: number)
        : Response(status: 503)
    }
  }

  @Test func servesStaleWithinTheWindow() async throws {
    let setup = Self.origin("max-age=1, stale-if-error=60")
    _ = try await setup.body()
    setup.clock.advance(seconds: 30)
    #expect(try await setup.body() == "response 1")
    setup.clock.advance(seconds: 60)
    #expect(try await setup.body() != "response 1")
  }

  @Test func mustRevalidateForbidsIt() async throws {
    let setup = Self.origin("max-age=1, stale-if-error=60, must-revalidate")
    _ = try await setup.body()
    setup.clock.advance(seconds: 30)
    #expect(try await setup.body() != "response 1")
  }

  @Test func theRequestMayAskForIt() async throws {
    let setup = Self.origin("max-age=1")
    _ = try await setup.body()
    setup.clock.advance(seconds: 30)
    let body = try await setup.body {
      $0.headerList.set(name: "Cache-Control", value: "stale-if-error=60")
    }
    #expect(body == "response 1")
  }
}
