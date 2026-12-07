import Fetch
import Testing
import WebURL

@testable import HTTPCache

/// Stored responses are kept per network partition key (the site of the request's client's
/// top-level origin), so one site cannot learn what another loaded from the cache.
///
/// https://fetch.spec.whatwg.org/#determine-the-http-cache-partition
@Suite struct CachePartitionTests {
  static func setup() -> PrivateCacheTests.Setup {
    PrivateCacheTests.Setup { _, number in
      TestOrigin.ok([("Cache-Control", "max-age=100")], number: number)
    }
  }

  static func from(_ topLevel: String?) -> (inout Request) -> Void {
    { request in
      request.client = topLevel.map { RequestClient(creationURL: WebURL($0)!) }
    }
  }

  @Test func theSameSiteSharesStoredResponses() async throws {
    let setup = Self.setup()
    #expect(try await setup.body(Self.from("https://a.example.com/")) == "response 1")
    #expect(try await setup.body(Self.from("https://b.example.com/")) == "response 1")
  }

  @Test func anotherSiteDoesNot() async throws {
    let setup = Self.setup()
    #expect(try await setup.body(Self.from("https://example.com/")) == "response 1")
    #expect(try await setup.body(Self.from("https://example.org/")) == "response 2")
    #expect(try await setup.body(Self.from(nil)) == "response 3")
    #expect(try await setup.body(Self.from("https://example.com/")) == "response 1")
  }

  @Test func invalidationStaysInItsPartition() async throws {
    let setup = Self.setup()
    _ = try await setup.body(Self.from("https://example.com/"))
    _ = try await setup.body(Self.from("https://example.org/"))
    _ = try await setup.body { request in
      Self.from("https://example.org/")(&request)
      request.method = .post
    }
    #expect(try await setup.body(Self.from("https://example.com/")) == "response 1")
    #expect(try await setup.body(Self.from("https://example.org/")) == "response 4")
  }
}
