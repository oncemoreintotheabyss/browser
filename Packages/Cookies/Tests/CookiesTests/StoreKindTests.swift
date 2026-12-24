import Cookies
import Foundation
import Testing

@testable import CookiesTestSupport

/// The same behavior from every store. The algorithms are shared (`CookieJar`), so these check
/// what each store's table does with them: lookups, replacement, ordering, expiry, eviction.
struct StoreKindTests {
  private let url = "https://www.example.com/a/b"

  @Test(arguments: StoreKind.allCases)
  func storesAndRetrievesEveryField(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    let header =
      "n\u{E9}=v\u{FF}; Domain=example.com; Path=/a; Secure; HttpOnly; SameSite=Strict; Max-Age=60"
    let stored = try #require(try await harness.set(url, header).first ?? nil)
    let listed = try await harness.store.cookies()
    #expect(listed == [stored])
    #expect(stored.name == "n\u{E9}")
    #expect(stored.value == "v\u{FF}")
    #expect(stored.domain == "example.com")
    #expect(!stored.isHostOnly)
    #expect(stored.isSecureOnly && stored.isHTTPOnly && stored.isPersistent)
    #expect(stored.sameSite == .strict)
    #expect(stored.expiryTime == harness.clock.now().addingTimeInterval(60))
  }

  @Test(arguments: StoreKind.allCases)
  func replacesAndOrders(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    try await harness.set(url, "a=1; Path=/", "b=2", "c=3; Path=/", "a=4; Path=/")
    #expect(try await harness.cookies(url) == "b=2; a=4; c=3")
  }

  @Test(arguments: StoreKind.allCases)
  func findsCookiesByDomainAndHostOnlyFlag(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    try await harness.set(url, "host=1; Path=/", "domain=1; Domain=example.com; Path=/")
    #expect(try await harness.cookies("https://example.com/") == "domain=1")
    #expect(try await harness.cookies("https://other.www.example.com/") == "domain=1")
  }

  @Test(arguments: StoreKind.allCases)
  func expiresAndEndsSessions(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    try await harness.set(url, "short=1; Max-Age=10", "long=1; Max-Age=100", "session=1")
    harness.clock.advance(by: 11)
    #expect(try await harness.store.cookies().map(\.name).sorted() == ["long", "session"])
    try await harness.store.endSession()
    #expect(try await harness.store.cookies().map(\.name) == ["long"])
    try await harness.store.removeAll()
    #expect(try await harness.store.cookies().isEmpty)
  }

  @Test(arguments: StoreKind.allCases)
  func setsAndListsScriptCookies(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    let script = StoreHarness.request(url, api: .nonHTTP)
    #expect(try await harness.store.set(CookieInit(name: "a", value: "1"), for: script))
    #expect(try await !harness.store.set(CookieInit(name: "a;", value: "1"), for: script))
    try await harness.set(url, "b=2")
    #expect(try await harness.store.cookieList(for: script).map(\.name) == ["b", "a"])
  }

  @Test(arguments: StoreKind.allCases)
  func refusesAnHttpOnlyOverwriteFromScript(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    try await harness.set(url, "a=1; HttpOnly")
    let script = StoreHarness.request(url, api: .nonHTTP)
    #expect(try await harness.store.receive(setCookie: "a=2", for: script) == nil)
  }

  @Test(arguments: StoreKind.allCases)
  func removesExcessCookies(kind: StoreKind) async throws {
    let limits = CookieStoreLimits(cookiesPerDomain: 2, cookies: 3)
    let harness = try StoreHarness(kind, limits: limits)
    try await harness.set(url, "a=1", "b=1", "c=1")
    harness.clock.advance(by: 1)
    try await harness.set("https://other.example/", "d=1", "e=1")
    #expect(try await harness.store.cookies().map(\.name).sorted() == ["c", "d", "e"])
  }

  @Test(arguments: StoreKind.allCases)
  func updatesLastAccessTimes(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    try await harness.set(url, "a=1")
    harness.clock.advance(by: 5)
    _ = try await harness.cookies(url)
    #expect(try await harness.store.cookies().first?.lastAccessTime == harness.clock.now())
  }
}
