import Fetch
import Testing

@testable import HTTPCache

/// RFC 9111 section 4.2.1: of repeated `max-age` directives, the first is used.
@Suite struct RepeatedMaxAgeTests {
  typealias Setup = PrivateCacheTests.Setup

  static func origin(_ fields: [(String, String)]) -> Setup {
    Setup { _, number in TestOrigin.ok(fields, number: number) }
  }

  @Test func aFreshFirstMaxAgeOnOneLineIsUsed() async throws {
    let setup = Self.origin([("Cache-Control", "max-age=1800, max-age=1")])
    _ = try await setup.body()
    setup.clock.advance(seconds: 3)
    #expect(try await setup.body() == "response 1")
  }

  @Test func aFreshFirstMaxAgeOnTwoLinesIsUsed() async throws {
    let setup = Self.origin([("Cache-Control", "max-age=1800"), ("Cache-Control", "max-age=1")])
    _ = try await setup.body()
    setup.clock.advance(seconds: 3)
    #expect(try await setup.body() == "response 1")
  }

  @Test func aStaleFirstMaxAgeIsUsed() async throws {
    let setup = Self.origin([("Cache-Control", "max-age=1, max-age=1800")])
    _ = try await setup.body()
    setup.clock.advance(seconds: 3)
    #expect(try await setup.body() == "response 2")
  }
}
