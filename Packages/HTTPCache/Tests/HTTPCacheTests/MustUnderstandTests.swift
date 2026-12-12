import Fetch
import Testing

@testable import HTTPCache

/// `Cache-Control: must-understand` (RFC 9111 section 5.2.2.3): with a status the cache
/// understands, `no-store` beside it is ignored; with any other, the response is not stored.
@Suite struct MustUnderstandTests {
  typealias Setup = PrivateCacheTests.Setup

  static func origin(status: Int, _ cacheControl: String) -> Setup {
    Setup { _, number in
      var response = TestOrigin.ok([("Cache-Control", cacheControl)], number: number)
      response.status = status
      return response
    }
  }

  @Test func anUnderstoodStatusIsStoredDespiteNoStore() async throws {
    let setup = Self.origin(status: 200, "max-age=100, no-store, must-understand")
    _ = try await setup.body()
    #expect(try await setup.body() == "response 1")
  }

  @Test func anUnknownStatusIsNotStored() async throws {
    let setup = Self.origin(status: 599, "max-age=100, must-understand")
    _ = try await setup.body()
    #expect(try await setup.body() == "response 2")
  }
}
