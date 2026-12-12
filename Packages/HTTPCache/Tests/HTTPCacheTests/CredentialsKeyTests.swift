import Fetch
import Testing

@testable import HTTPCache

/// A response to a request that includes credentials and one to a request that does not are
/// stored apart, so neither is reused for the other (whatwg/fetch#1253, as Firefox does).
@Suite struct CredentialsKeyTests {
  static func setup() -> PrivateCacheTests.Setup {
    PrivateCacheTests.Setup { _, number in
      TestOrigin.ok([("Cache-Control", "max-age=100")], number: number)
    }
  }

  static func credentials(_ mode: CredentialsMode) -> (inout Request) -> Void {
    { $0.credentialsMode = mode }
  }

  @Test func anAnonymousResponseIsNotReusedWithCredentials() async throws {
    let setup = Self.setup()
    #expect(try await setup.body(Self.credentials(.omit)) == "response 1")
    #expect(try await setup.body(Self.credentials(.include)) == "response 2")
    #expect(try await setup.body(Self.credentials(.omit)) == "response 1")
  }

  @Test func sameOriginWithBasicTaintingIncludesThem() async throws {
    let setup = Self.setup()
    #expect(try await setup.body(Self.credentials(.include)) == "response 1")
    #expect(try await setup.body(Self.credentials(.sameOrigin)) == "response 1")
  }

  @Test func anUnsafeRequestInvalidatesBoth() async throws {
    let setup = Self.setup()
    _ = try await setup.body(Self.credentials(.omit))
    _ = try await setup.body(Self.credentials(.include))
    _ = try await setup.body { $0.method = .post }
    #expect(try await setup.body(Self.credentials(.omit)) == "response 4")
    #expect(try await setup.body(Self.credentials(.include)) == "response 5")
  }
}
