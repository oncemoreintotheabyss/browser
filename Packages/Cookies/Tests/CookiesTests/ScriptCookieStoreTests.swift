import Cookies
import Testing
import WebURL

@testable import CookiesTestSupport

/// The Cookie Store API's method steps and its "query cookies", "set a cookie", and "delete a
/// cookie" (https://cookiestore.spec.whatwg.org/#algorithms), over a store.
struct ScriptCookieStoreTests {
  private let store = InMemoryCookieStore(clock: ManualClock())

  private func scripts(_ url: String = "https://example.com/dir/page.html") -> ScriptCookieStore {
    ScriptCookieStore(store: store, url: WebURL(url)!)
  }

  private func rejection(_ body: () async throws -> Void) async -> ScriptCookieError? {
    do {
      try await body()
      return nil
    } catch let error as ScriptCookieError {
      return error
    } catch {
      return .typeError("unexpected \(error)")
    }
  }

  @Test func setsAndGetsACookie() async throws {
    try await scripts().set(CookieInit(name: "a", value: "1"))
    #expect(try await scripts().get(name: "a") == CookieListItem(name: "a", value: "1"))
    #expect(try await scripts().get(name: "b") == nil)
  }

  @Test func setsASecureStrictCookieAtTheRootPath() async throws {
    try await scripts().set(CookieInit(name: "a", value: "1"))
    let cookie = try #require(try await store.cookies().first)
    #expect(cookie.isSecureOnly)
    #expect(cookie.sameSite == .strict)
    #expect(cookie.path == "/")
    #expect(cookie.isHostOnly)
  }

  @Test func getsAllCookiesOrByName() async throws {
    try await scripts().set(CookieInit(name: "a", value: "1"))
    try await scripts().set(CookieInit(name: "b", value: "2"))
    let all = try await scripts().getAll(CookieStoreGetOptions())
    #expect(all.map(\.name) == ["a", "b"])
    #expect(try await scripts().getAll(CookieStoreGetOptions(name: " b ")).map(\.value) == ["2"])
  }

  @Test func doesNotShowHttpOnlyCookies() async throws {
    let request = CookieRequest(url: WebURL("https://example.com/")!, sameSiteStatus: .sameSite)
    try await store.receive(setCookie: "a=1; HttpOnly", for: request)
    #expect(try await scripts().get(name: "a") == nil)
  }

  @Test func encodesNamesAndValuesAsUTF8() async throws {
    try await scripts().set(CookieInit(name: "\u{2615}", value: "caf\u{E9}"))
    #expect(try await store.cookies().first?.name == "\u{E2}\u{98}\u{95}")
    #expect(try await scripts().get(name: "\u{2615}")?.value == "caf\u{E9}")
  }

  @Test func trimsSpacesAndTabsFromNameAndValue() async throws {
    try await scripts().set(CookieInit(name: " \ta\t ", value: "  1 "))
    #expect(try await scripts().get(name: "a") == CookieListItem(name: "a", value: "1"))
  }

  @Test func rejectsNamesAndValuesTheHeaderCouldNotCarry() async {
    let invalid = [
      CookieInit(name: "a;b", value: "1"), CookieInit(name: "a", value: "1;2"),
      CookieInit(name: "a\u{1}", value: "1"), CookieInit(name: "a", value: "1\u{7F}"),
      CookieInit(name: "a=b", value: "1"), CookieInit(name: "", value: ""),
      CookieInit(name: "", value: "a=b"), CookieInit(name: "", value: "__Secure-a"),
      CookieInit(name: "__Host-Http-a", value: "1"), CookieInit(name: "__http-a", value: "1"),
      CookieInit(name: "a", value: String(repeating: "x", count: 4096)),
    ]
    for cookie in invalid {
      #expect(await rejection { try await scripts().set(cookie) } != nil, "\(cookie.name)")
    }
  }

  @Test func allowsTabsInsideAValue() async throws {
    try await scripts().set(CookieInit(name: "a", value: "1\t2"))
    #expect(try await scripts().get(name: "a")?.value == "1\t2")
  }

  @Test func setsAnEmptyNamedCookie() async throws {
    try await scripts().set(CookieInit(name: "", value: "value"))
    #expect(try await scripts().get(name: "") == CookieListItem(name: "", value: "value"))
  }

  @Test func acceptsTheHostOrARegistrableSuffixOfItAsDomain() async throws {
    let page = scripts("https://www.example.com/")
    try await page.set(CookieInit(name: "a", value: "1", domain: "www.example.com"))
    try await page.set(CookieInit(name: "b", value: "2", domain: "EXAMPLE.com"))
    let domains = try await store.cookies().map(\.domain).sorted()
    #expect(domains == ["example.com", "www.example.com"])
    #expect(try await store.cookies().allSatisfy { !$0.isHostOnly })
  }

  @Test func rejectsADomainThatIsNotTheHostOrARegistrableSuffix() async {
    let page = scripts("https://www.example.com/")
    for domain in [".example.com", "com", "other.com", "ww.example.com", "", "a/b"] {
      let cookie = CookieInit(name: "a", value: "1", domain: domain)
      #expect(await rejection { try await page.set(cookie) } != nil, "\(domain)")
    }
    let host = CookieInit(name: "__Host-a", value: "1", domain: "www.example.com")
    #expect(await rejection { try await page.set(host) } != nil)
    let long = CookieInit(
      name: "a", value: "1", domain: String(repeating: "a.", count: 520) + "www.example.com")
    #expect(await rejection { try await scripts("https://\(long.domain!)/").set(long) } != nil)
  }

  @Test func checksThePath() async throws {
    for path in ["dir", "/" + String(repeating: "x", count: 1024)] {
      let cookie = CookieInit(name: "a", value: "1", path: path)
      #expect(await rejection { try await scripts().set(cookie) } != nil)
    }
    let host = CookieInit(name: "__Host-a", value: "1", path: "/dir")
    #expect(await rejection { try await scripts().set(host) } != nil)

    try await scripts().set(CookieInit(name: "a", value: "1", path: ""))
    #expect(try await store.cookies().first?.path == "/dir")
  }

  @Test func expiresByTimestampOrMaxAgeButNotBoth() async throws {
    let both = CookieInit(name: "a", value: "1", expires: 0, maxAge: 1)
    #expect(await rejection { try await scripts().set(both) } != nil)

    let now = 1_700_000_000_000.0
    try await scripts().set(CookieInit(name: "a", value: "1", expires: now + 60_000))
    try await scripts().set(CookieInit(name: "b", value: "2", maxAge: 60))
    try await scripts().set(CookieInit(name: "c", value: "3", expires: now - 60_000))
    let expiries = try await store.cookies().sorted { $0.name < $1.name }.map(\.expiryTime)
    #expect(expiries.map(\.timeIntervalSince1970) == [1_700_000_060, 1_700_000_060])
  }

  @Test func deletesACookie() async throws {
    try await scripts().set(CookieInit(name: "a", value: "1"))
    try await scripts().set(CookieInit(name: "b", value: "2", path: "/dir"))
    try await scripts().delete(CookieStoreDeleteOptions(name: "a"))
    try await scripts().delete(CookieStoreDeleteOptions(name: "b"))
    #expect(try await scripts().getAll(CookieStoreGetOptions()).map(\.name) == ["b"])
    try await scripts().delete(CookieStoreDeleteOptions(name: "b", path: "/dir"))
    #expect(try await store.cookies().isEmpty)
  }

  @Test func deletesAnEmptyNamedCookie() async throws {
    try await scripts().set(CookieInit(name: "", value: "value"))
    try await scripts().delete(CookieStoreDeleteOptions(name: ""))
    #expect(try await store.cookies().isEmpty)
  }

  @Test func rejectsEveryMethodInAnOpaqueOrigin() async {
    let page = scripts("data:text/html,x")
    #expect(await rejection { _ = try await page.get(name: "a") } == .securityError)
    #expect(
      await rejection { _ = try await page.getAll(CookieStoreGetOptions()) } == .securityError)
    #expect(
      await rejection { try await page.set(CookieInit(name: "a", value: "1")) } == .securityError)
    #expect(
      await rejection { try await page.delete(CookieStoreDeleteOptions(name: "a")) }
        == .securityError)
  }

  @Test func rejectsAGetWithEmptyOptions() async {
    #expect(await rejection { _ = try await scripts().get(CookieStoreGetOptions()) } != nil)
  }

  @Test func acceptsOnlyTheCreationURLAsTheURLOption() async throws {
    try await scripts().set(CookieInit(name: "a", value: "1"))
    let same = CookieStoreGetOptions(url: "page.html#fragment")
    #expect(try await scripts().getAll(same).map(\.name) == ["a"])
    for url in ["other.html", "https://example.org/dir/page.html", "http://[::1"] {
      let options = CookieStoreGetOptions(name: "a", url: url)
      #expect(await rejection { _ = try await scripts().get(options) } != nil, "\(url)")
    }
  }
}
