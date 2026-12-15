import Fetch
import Testing

@testable import HTTPCache

/// `Cache-Control` request directives that decide whether the cache is used at all: `no-store`
/// (RFC 9111 section 5.2.1.5) and `only-if-cached` (section 5.2.1.7).
@Suite struct RequestCacheControlTests {
  typealias Setup = PrivateCacheTests.Setup

  static func asking(_ directives: String) -> (inout Request) -> Void {
    { $0.headerList.set(name: "Cache-Control", value: directives) }
  }

  static func origin(_ cacheControl: String) -> Setup {
    Setup { _, number in
      TestOrigin.ok([("Cache-Control", cacheControl)], number: number)
    }
  }

  @Test func noStoreIsNotAnsweredFromTheCache() async throws {
    let setup = Self.origin("max-age=100")
    _ = try await setup.body()
    #expect(try await setup.body(Self.asking("no-store")) == "response 2")
  }

  @Test func noStoreIsNotStored() async throws {
    let setup = Self.origin("max-age=100")
    _ = try await setup.body(Self.asking("no-store"))
    #expect(try await setup.body() == "response 2")
  }

  /// RFC 9111 section 5.4 deprecates `Pragma`, and no longer has `Pragma: no-cache` stand in
  /// for `Cache-Control: no-cache`.
  @Test func pragmaNoCacheIsIgnored() async throws {
    let setup = Self.origin("max-age=100")
    _ = try await setup.body()
    let body = try await setup.body { $0.headerList.set(name: "Pragma", value: "no-cache") }
    #expect(body == "response 1")
  }

  @Test func onlyIfCachedWithNothingStoredIsA504() async throws {
    let setup = Self.origin("max-age=100")
    var request = Request.navigation(to: PrivateCacheTests.url)
    Self.asking("only-if-cached")(&request)
    let response = await setup.fetcher.fetch(request)
    #expect(response.status == 504)
    #expect(setup.origin.requests.isEmpty)
  }

  @Test func onlyIfCachedUsesAFreshStoredResponse() async throws {
    let setup = Self.origin("max-age=100")
    _ = try await setup.body()
    #expect(try await setup.body(Self.asking("only-if-cached")) == "response 1")
    #expect(setup.origin.requests.count == 1)
  }

  @Test func onlyIfCachedDoesNotValidateAStaleOne() async throws {
    let setup = Self.origin("max-age=1")
    _ = try await setup.body()
    setup.clock.advance(seconds: 5)
    var request = Request.navigation(to: PrivateCacheTests.url)
    Self.asking("only-if-cached")(&request)
    let response = await setup.fetcher.fetch(request)
    #expect(response.status == 504)
    #expect(setup.origin.requests.count == 1)
  }
}
