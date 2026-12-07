import Foundation
import WebKit

/// URL sessions for the fetches a WebKit page makes beside WebKit (its
/// downloads and its icon), carrying the cookies WebKit has, so a file or an
/// icon behind a login comes back as it would to the page.
enum WebKitCookieSession {
  /// A session with a copy of the default data store's cookies, the store a
  /// `WebPage` made with the default configuration uses. Cookies the
  /// response sets go to the copy, not back to WebKit.
  @MainActor
  static func session() async -> URLSession {
    let cookies = await WKWebsiteDataStore.default().httpCookieStore.allCookies()
    return URLSession(configuration: configuration(with: cookies))
  }

  /// An ephemeral configuration whose cookie storage holds `cookies`.
  static func configuration(with cookies: [HTTPCookie]) -> URLSessionConfiguration {
    let configuration = URLSessionConfiguration.ephemeral
    let storage = configuration.httpCookieStorage ?? HTTPCookieStorage()
    for cookie in cookies {
      storage.setCookie(cookie)
    }
    configuration.httpCookieStorage = storage
    configuration.httpCookieAcceptPolicy = .always
    return configuration
  }
}
