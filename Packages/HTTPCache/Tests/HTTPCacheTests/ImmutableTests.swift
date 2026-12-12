import Fetch
import Testing

@testable import HTTPCache

/// `Cache-Control: immutable` (RFC 8246): a fresh response is reused without validation even
/// when a reload asks for it with `max-age=0`, which Fetch's "no-cache" mode sends.
@Suite struct ImmutableTests {
  typealias Setup = PrivateCacheTests.Setup

  static func origin(_ cacheControl: String) -> Setup {
    Setup { _, number in
      TestOrigin.ok([("Cache-Control", cacheControl), ("ETag", "\"\(number)\"")], number: number)
    }
  }

  @Test func aFreshImmutableResponseIsNotValidatedOnReload() async throws {
    let setup = Self.origin("max-age=100, immutable")
    _ = try await setup.body()
    setup.clock.advance(seconds: 5)
    #expect(try await setup.body { $0.cacheMode = .noCache } == "response 1")
    #expect(setup.origin.requests.count == 1)
  }

  @Test func aMutableOneIs() async throws {
    let setup = Self.origin("max-age=100")
    _ = try await setup.body()
    setup.clock.advance(seconds: 5)
    _ = try await setup.body { $0.cacheMode = .noCache }
    #expect(setup.origin.requests.count == 2)
  }

  @Test func aMutableOneOfAgeZeroIs() async throws {
    let setup = Self.origin("max-age=100")
    _ = try await setup.body()
    _ = try await setup.body { $0.cacheMode = .noCache }
    #expect(setup.origin.requests.count == 2)
  }

  @Test func anImmutableOneOfAgeZeroIsNot() async throws {
    let setup = Self.origin("max-age=100, immutable")
    _ = try await setup.body()
    _ = try await setup.body { $0.cacheMode = .noCache }
    #expect(setup.origin.requests.count == 1)
  }

  @Test func aStaleImmutableResponseIsValidated() async throws {
    let setup = Self.origin("max-age=1, immutable")
    _ = try await setup.body()
    setup.clock.advance(seconds: 5)
    _ = try await setup.body { $0.cacheMode = .noCache }
    #expect(setup.origin.requests.count == 2)
  }
}
