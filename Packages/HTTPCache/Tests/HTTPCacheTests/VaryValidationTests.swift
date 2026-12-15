import Fetch
import Testing

@testable import HTTPCache

/// When no stored response's `Vary`ing fields match a request, the cache asks the server with
/// a stored response's entity tag whether that is the representation it selects (RFC 9111
/// sections 4.1 and 4.3.1); a 304 says it is.
@Suite struct VaryValidationTests {
  typealias Setup = PrivateCacheTests.Setup

  static let stored: [(String, String)] = [
    ("Cache-Control", "max-age=100"), ("ETag", "\"a\""), ("Vary", "Abc"),
    ("Last-Modified", "Mon, 01 Jan 2024 00:00:00 GMT"),
  ]

  /// Answers a request that names the stored entity tag with a 304, and any other with a new
  /// 200.
  static func origin() -> Setup {
    Setup { request, number in
      guard request.headerList.get("If-None-Match") == "\"a\"" else {
        return TestOrigin.ok(stored, number: number)
      }
      return Response(status: 304, headerList: HeaderList([Header(name: "ETag", value: "\"a\"")]))
    }
  }

  static func abc(_ value: String) -> (inout Request) -> Void {
    { $0.headerList.set(name: "Abc", value: value) }
  }

  @Test func asksWithTheStoredEntityTagAndA304ServesIt() async throws {
    let setup = Self.origin()
    _ = try await setup.body(Self.abc("123"))
    #expect(try await setup.body(Self.abc("456")) == "response 1")
    #expect(setup.origin.requests.count == 2)
    let validating = setup.origin.requests[1].headerList
    #expect(validating.get("If-None-Match") == "\"a\"")
    #expect(validating.get("If-Modified-Since") == nil)
  }

  @Test func a200IsServedAndStored() async throws {
    let setup = Setup { _, number in TestOrigin.ok(Self.stored, number: number) }
    _ = try await setup.body(Self.abc("123"))
    #expect(try await setup.body(Self.abc("456")) == "response 2")
    #expect(try await setup.body(Self.abc("456")) == "response 2")
    #expect(setup.origin.requests.count == 2)
  }

  @Test func aDisconnectDoesNotServeIt() async throws {
    let setup = Setup { _, number in
      number == 1
        ? TestOrigin.ok(Self.stored, number: number)
        : .networkError(NetworkError(.connectionLost, "the server disconnected"))
    }
    _ = try await setup.body(Self.abc("123"))
    #expect(try await setup.body(Self.abc("456")) == "")
  }

  @Test(arguments: [CacheMode.forceCache, .onlyIfCached])
  func aModeThatSkipsValidationDoesNotServeIt(mode: CacheMode) async throws {
    let setup = Self.origin()
    _ = try await setup.body(Self.abc("123"))
    let body = try await setup.body {
      Self.abc("456")(&$0)
      $0.cacheMode = mode
    }
    #expect(body != "response 1")
  }
}
