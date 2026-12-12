import Fetch
import Testing
import WebURL

@testable import HTTPCache

/// A response with `No-Vary-Search` answers requests whose URLs differ from its own only in
/// what it does not vary on.
@Suite struct NoVarySearchCacheTests {
  typealias Setup = PrivateCacheTests.Setup

  static func origin(_ noVarySearch: String?) -> Setup {
    var headers = [("Cache-Control", "max-age=100"), ("ETag", "\"a\"")]
    if let noVarySearch { headers.append(("No-Vary-Search", noVarySearch)) }
    return Setup { [headers] request, number in
      if request.headerList.contains("If-None-Match") {
        return Response(status: 304, headerList: HeaderList())
      }
      return TestOrigin.ok(headers, number: number)
    }
  }

  static func query(_ query: String) -> (inout Request) -> Void {
    { $0.currentURL = WebURL("https://origin.test/resource?\(query)")! }
  }

  @Test func aRequestDifferingInIgnoredParametersIsAnswered() async throws {
    let setup = Self.origin("params=(\"utm\")")
    _ = try await setup.body(Self.query("utm=1&a=1"))
    #expect(try await setup.body(Self.query("utm=2&a=1")) == "response 1")
    #expect(try await setup.body(Self.query("utm=2&a=2")) == "response 2")
  }

  @Test func withoutTheFieldQueriesMustBeTheSame() async throws {
    let setup = Self.origin(nil)
    _ = try await setup.body(Self.query("a=1&b=2"))
    #expect(try await setup.body(Self.query("b=2&a=1")) == "response 2")
    #expect(try await setup.body(Self.query("a=1&b=2")) == "response 1")
  }

  @Test func aNewerResponseForTheExactURLReplacesIt() async throws {
    let setup = Self.origin("key-order")
    _ = try await setup.body(Self.query("a=1&b=2"))
    _ = try await setup.body { request in
      Self.query("a=1&b=2")(&request)
      request.cacheMode = .reload
    }
    #expect(try await setup.body(Self.query("b=2&a=1")) == "response 2")
  }

  @Test func itIsFreshenedByA304() async throws {
    let setup = Self.origin("key-order")
    _ = try await setup.body(Self.query("a=1&b=2"))
    setup.clock.advance(seconds: 200)
    #expect(try await setup.body(Self.query("b=2&a=1")) == "response 1")
    #expect(try await setup.body(Self.query("b=2&a=1")) == "response 1")
    #expect(setup.origin.requests.count == 2)
  }

  @Test func anUnsafeRequestInvalidatesIt() async throws {
    let setup = Self.origin("key-order")
    _ = try await setup.body(Self.query("a=1&b=2"))
    _ = try await setup.body { request in
      Self.query("a=1&b=2")(&request)
      request.method = .post
    }
    #expect(try await setup.body(Self.query("b=2&a=1")) == "response 3")
  }
}
