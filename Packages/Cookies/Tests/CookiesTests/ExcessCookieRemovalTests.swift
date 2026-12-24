import Cookies
import Testing

@testable import CookiesTestSupport

/// "Remove excess cookies", RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22) 5.7.
struct ExcessCookieRemovalTests {
  @Test func removesTheLeastRecentlyUsedCookieOfAFullDomain() async throws {
    let harness = StoreHarness(limits: CookieStoreLimits(cookiesPerDomain: 3, cookies: 100))
    let url = "https://example.com/"
    try await harness.set(url, "a=1", "b=1", "c=1")
    harness.clock.advance(by: 1)
    _ = try await harness.store.cookieString(for: StoreHarness.request("https://example.com/"))
    harness.clock.advance(by: 1)
    try await harness.set(url, "d=1")
    #expect(try await harness.cookies(url) == "b=1; c=1; d=1")
  }

  @Test func removesCookiesThatAreNotSecureFirst() async throws {
    let harness = StoreHarness(limits: CookieStoreLimits(cookiesPerDomain: 3, cookies: 100))
    let url = "https://example.com/"
    try await harness.set(url, "secure=1; Secure", "a=1", "b=1")
    harness.clock.advance(by: 1)
    try await harness.set(url, "c=1")
    #expect(try await harness.cookies(url) == "secure=1; b=1; c=1")
  }

  @Test func removesTheLeastRecentlyUsedCookieOfAFullStore() async throws {
    let harness = StoreHarness(limits: CookieStoreLimits(cookiesPerDomain: 10, cookies: 2))
    try await harness.set("https://one.example/", "a=1")
    harness.clock.advance(by: 1)
    try await harness.set("https://two.example/", "b=1")
    harness.clock.advance(by: 1)
    try await harness.set("https://three.example/", "c=1")
    #expect(try await harness.store.cookies().map(\.name).sorted() == ["b", "c"])
  }
}
