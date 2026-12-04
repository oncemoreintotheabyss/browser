import Cookies
import Testing

/// RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22) 5.7 steps 17 to 19, and the
/// `SameSite` condition of 5.8.3 step 3.
struct SameSiteTests {
  private let harness = StoreHarness()
  private let url = "https://example.com/"

  private func cookieString(
    _ status: SameSiteStatus,
    method: String = "GET",
    isTopLevelNavigation: Bool = false,
    api: CookieAPI = .http
  ) async throws -> String {
    let request = StoreHarness.request(
      url,
      status,
      api: api,
      method: method,
      isTopLevelNavigation: isTopLevelNavigation
    )
    return try await harness.store.cookieString(for: request)
  }

  private func setAll() async throws {
    try await harness.set(
      url,
      "strict=1; SameSite=Strict",
      "lax=1; SameSite=Lax",
      "default=1",
      "none=1; SameSite=None; Secure"
    )
  }

  @Test func sendsEveryCookieWithASameSiteRequest() async throws {
    try await setAll()
    #expect(try await cookieString(.sameSite) == "strict=1; lax=1; default=1; none=1")
  }

  @Test func sendsOnlyNoneWithACrossSiteSubresourceRequest() async throws {
    try await setAll()
    #expect(try await cookieString(.crossSite) == "none=1")
  }

  @Test func sendsLaxAndDefaultWithASafeCrossSiteTopLevelNavigation() async throws {
    try await setAll()
    #expect(
      try await cookieString(.crossSite, isTopLevelNavigation: true) == "lax=1; default=1; none=1")
  }

  @Test func withholdsLaxFromAnUnsafeCrossSiteNavigation() async throws {
    try await setAll()
    #expect(
      try await cookieString(.crossSite, method: "POST", isTopLevelNavigation: true) == "none=1")
  }

  @Test func withholdsLaxFromACrossSiteNonHTTPRetrieval() async throws {
    try await setAll()
    #expect(
      try await cookieString(.crossSite, isTopLevelNavigation: true, api: .nonHTTP) == "none=1")
  }

  @Test func requiresSecureForSameSiteNone() async throws {
    #expect(try await harness.set(url, "a=1; SameSite=None") == [nil])
  }

  @Test func keepsTheLastSameSiteValue() async throws {
    let stored = try await harness.set(url, "a=1; SameSite=Strict; SameSite=bogus")
    #expect(stored.first??.sameSite == .default)
  }

  @Test func refusesARestrictedCookieFromACrossSiteSubresource() async throws {
    let request = StoreHarness.request(url, .crossSite)
    #expect(try await harness.store.receive(setCookie: "a=1; SameSite=Lax", for: request) == nil)
    #expect(try await harness.store.receive(setCookie: "b=2", for: request) == nil)
    let none = try await harness.store.receive(
      setCookie: "c=3; SameSite=None; Secure", for: request)
    #expect(none?.name == "c")
  }

  @Test func acceptsAnyCookieFromACrossSiteTopLevelNavigation() async throws {
    let request = StoreHarness.request(url, .crossSite, method: "POST", isTopLevelNavigation: true)
    let stored = try await harness.store.receive(setCookie: "a=1; SameSite=Strict", for: request)
    #expect(stored?.name == "a")
  }

  @Test func refusesARestrictedCookieFromACrossSiteDocument() async throws {
    let request = StoreHarness.request(url, .crossSite, api: .nonHTTP, isTopLevelNavigation: true)
    #expect(try await harness.store.receive(setCookie: "a=1", for: request) == nil)
  }
}
