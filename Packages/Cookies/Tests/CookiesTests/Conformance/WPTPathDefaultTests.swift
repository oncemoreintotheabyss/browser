import Cookies
import Foundation
import Testing

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/path/default.html`. A frame at `/cookies/resources/set.py?cookies-path-default=1`
/// sets the cookie with no Path, so its default path is `/cookies/resources`; the cookie must
/// show in `document.cookie` of a frame at `/cookies/resources/echo-cookie.html`, and be gone
/// after that frame's `expireCookies()`, which is testdriver's `delete_all_cookies` (the store's
/// `removeAll()`).
struct WPTPathDefaultTests {
  private static let upstreamFile = "cookies/path/default.html"
  private static let echoCookie = "/cookies/resources/echo-cookie.html"

  @Test func defaultPath() async throws {
    let page = WPTPage("http://web-platform.test/\(Self.upstreamFile)")
    try await page.receive(
      ["cookies-path-default=1"], from: "/cookies/resources/set.py?cookies-path-default=1")
    let isSet = try await isCookieSet(in: page)
    try await page.store.removeAll()
    let isSetAfterExpiring = try await isCookieSet(in: page)

    let outcome = Outcome(
      name: "Test for default cookie path", passed: isSet && !isSetAfterExpiring)
    try WPTNotRunYetTests.check([outcome], upstreamFile: Self.upstreamFile)
  }

  /// The frame's `isCookieSet('cookies-path-default')`: `document.cookie` matches the name
  /// followed by `=1`.
  private func isCookieSet(in page: WPTPage) async throws -> Bool {
    try await page.documentCookie(in: Self.echoCookie).contains("cookies-path-default=1")
  }
}
