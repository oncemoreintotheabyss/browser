import Cookies
import Testing

@testable import CookiesTestSupport

/// RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22) 5.7: expiry, replacement,
/// eviction, and the end of a session; and the order of 5.8.3 step 4.
struct StorageLifetimeTests {
  private let harness = StoreHarness()
  private let url = "https://example.com/"

  @Test func replacesACookieWithTheSameNameDomainAndPath() async throws {
    try await harness.set(url, "a=1", "b=2", "a=3")
    #expect(try await harness.cookies(url) == "a=3; b=2")
  }

  @Test func keepsCookiesThatDifferInPathOrHostOnly() async throws {
    try await harness.set(url, "a=1", "a=2; Path=/", "a=3; Domain=example.com")
    #expect(try await harness.store.cookies().count == 2)
    #expect(try await harness.cookies(url) == "a=2; a=3")
  }

  @Test func ordersByLongerPathThenEarlierCreation() async throws {
    try await harness.set(
      "https://example.com/a/b/c", "short=1; Path=/", "long=1", "middle=1; Path=/a")
    harness.clock.advance(by: 1)
    try await harness.set(url, "short2=1; Path=/")
    #expect(
      try await harness.cookies("https://example.com/a/b/c")
        == "long=1; middle=1; short=1; short2=1")
  }

  @Test func expiresACookieWhenTheClockPassesItsExpiry() async throws {
    try await harness.set(url, "a=1; Max-Age=60", "b=2")
    harness.clock.advance(by: 59)
    #expect(try await harness.cookies(url) == "a=1; b=2")
    harness.clock.advance(by: 2)
    #expect(try await harness.cookies(url) == "b=2")
  }

  @Test func deletesACookieWithAnExpiryInThePast() async throws {
    try await harness.set(url, "a=1", "b=2")
    let stored = try await harness.set(
      url, "a=gone; Max-Age=0", "b=gone; Expires=Thu, 01 Jan 1970 00:00:00 GMT")
    #expect(stored == [nil, nil])
    #expect(try await harness.cookies(url) == "")
  }

  @Test func prefersMaxAgeOverExpires() async throws {
    let stored = try await harness.set(
      url, "a=1; Max-Age=60; Expires=Thu, 01 Jan 1970 00:00:00 GMT")
    #expect(stored.first??.expiryTime == harness.clock.now().addingTimeInterval(60))
    #expect(stored.first??.isPersistent == true)
  }

  @Test func removesSessionCookiesWhenTheSessionEnds() async throws {
    try await harness.set(url, "session=1", "persistent=1; Max-Age=600")
    try await harness.store.endSession()
    #expect(try await harness.cookies(url) == "persistent=1")
  }

  @Test func removesEverything() async throws {
    try await harness.set(url, "a=1", "b=1; Max-Age=600")
    try await harness.store.removeAll()
    #expect(try await harness.store.cookies().isEmpty)
  }

  @Test func updatesTheLastAccessTimeOfRetrievedCookies() async throws {
    try await harness.set(url, "a=1")
    harness.clock.advance(by: 10)
    _ = try await harness.cookies(url)
    let cookie = try await harness.store.cookies().first
    #expect(cookie?.lastAccessTime == harness.clock.now())
    #expect(cookie?.creationTime == harness.clock.now().addingTimeInterval(-10))
  }
}
