import Fetch
import Testing

@testable import HTTPCache

/// A `POST` response with explicit freshness and a `Content-Location` naming its own URL is a
/// representation of that URL, and may answer a later `GET` (RFC 9111 section 4, RFC 9110
/// section 9.3.3).
@Suite struct PostResponseTests {
  typealias Setup = PrivateCacheTests.Setup

  static func origin(_ headers: [(String, String)]) -> Setup {
    Setup { _, number in TestOrigin.ok(headers, number: number) }
  }

  static func post(_ request: inout Request) {
    request.method = .post
    request.body = Array("12345".utf8)
  }

  @Test func answersALaterGet() async throws {
    let url = PrivateCacheTests.url.serialized
    let setup = Self.origin([("Cache-Control", "max-age=100"), ("Content-Location", url)])
    _ = try await setup.body(Self.post)
    #expect(try await setup.body() == "response 1")
  }

  /// RFC 5789 section 2: the same holds for a `PATCH` response.
  @Test func aPatchResponseAnswersALaterGet() async throws {
    let url = PrivateCacheTests.url.serialized
    let setup = Self.origin([("Cache-Control", "max-age=100"), ("Content-Location", url)])
    _ = try await setup.body {
      $0.method = Method("PATCH")
      $0.body = Array("12345".utf8)
    }
    #expect(try await setup.body() == "response 1")
  }

  @Test func notWithoutContentLocation() async throws {
    let setup = Self.origin([("Cache-Control", "max-age=100")])
    _ = try await setup.body(Self.post)
    #expect(try await setup.body() == "response 2")
  }

  @Test func notWhenContentLocationNamesAnotherURL() async throws {
    let setup = Self.origin([("Cache-Control", "max-age=100"), ("Content-Location", "/other")])
    _ = try await setup.body(Self.post)
    #expect(try await setup.body() == "response 2")
  }

  @Test func notWithoutExplicitFreshness() async throws {
    let url = PrivateCacheTests.url.serialized
    let setup = Self.origin([("Content-Location", url)])
    _ = try await setup.body(Self.post)
    #expect(try await setup.body() == "response 2")
  }
}
