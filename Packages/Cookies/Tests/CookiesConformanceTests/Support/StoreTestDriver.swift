import Cookies
import Foundation
import WPTTestharness
import WebURL

/// A page's `test_driver` cookie commands answered from the page's store, as a browser under
/// WebDriver answers them: every cookie a same-site HTTP request to the page's URL would
/// carry, HttpOnly ones too.
@MainActor
final class StoreTestDriver: TestDriving {
  private let store: any CookieStore

  init(store: any CookieStore) {
    self.store = store
  }

  func allCookies(
    for url: String, completion: @escaping @MainActor ([TestDriverCookie]) -> Void
  ) {
    let store = store
    Task { @MainActor in
      let cookies = (try? await store.cookieList(for: Self.request(url))) ?? []
      completion(cookies.map(Self.serialized))
    }
  }

  func deleteAllCookies(for url: String, completion: @escaping @MainActor () -> Void) {
    let store = store
    Task { @MainActor in
      let cookies = (try? await store.cookieList(for: Self.request(url))) ?? []
      for cookie in cookies {
        _ = try? await store.receive(
          setCookie: Self.expiring(cookie), for: Self.request(url))
      }
      completion()
    }
  }

  private static func request(_ url: String) -> CookieRequest {
    CookieRequest(url: WebURL(url)!, sameSiteStatus: .sameSite)
  }

  /// A `Set-Cookie` value that replaces `cookie` with one already expired, which removes it.
  private static func expiring(_ cookie: Cookie) -> String {
    let domain = cookie.isHostOnly ? "" : "; Domain=\(cookie.domain)"
    let secure = cookie.isSecureOnly ? "; Secure" : ""
    let httpOnly = cookie.isHTTPOnly ? "; HttpOnly" : ""
    return "\(cookie.name)=; Max-Age=0; Path=\(cookie.path)\(domain)\(secure)\(httpOnly)"
  }

  /// The serialized cookie: https://w3c.github.io/webdriver/#dfn-serialized-cookie
  private static func serialized(_ cookie: Cookie) -> TestDriverCookie {
    TestDriverCookie(
      name: cookie.name, value: cookie.value, path: cookie.path, domain: cookie.domain,
      secure: cookie.isSecureOnly, httpOnly: cookie.isHTTPOnly,
      expiry: cookie.isPersistent ? Int(cookie.expiryTime.timeIntervalSince1970) : nil,
      sameSite: sameSite(cookie.sameSite))
  }

  /// The policy the store holds the cookie to, which for one with no `SameSite` is `Lax`.
  private static func sameSite(_ sameSite: SameSite) -> String {
    switch sameSite {
    case .default, .lax: "Lax"
    case .none: "None"
    case .strict: "Strict"
    }
  }
}
