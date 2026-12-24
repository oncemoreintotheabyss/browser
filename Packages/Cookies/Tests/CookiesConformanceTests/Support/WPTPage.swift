import Cookies
import Foundation
import WebURL

@testable import CookiesTestSupport

/// A web-platform-tests page and a fresh store it runs against, for cases that set cookies
/// through responses or `document.cookie` and read them back the same two ways.
///
/// Text crosses into the store as HTML and wptserve carry it: `document.cookie` UTF-8 encodes
/// what is assigned to it and UTF-8 decodes what it returns, and a test server writes a
/// `Set-Cookie` value from a script string as UTF-8 bytes. The store holds those bytes as
/// isomorphic strings.
struct WPTPage {
  let url: WebURL
  let store: InMemoryCookieStore

  init(_ url: String, clock: ManualClock = ManualClock()) {
    self.url = WebURL(url)!
    store = InMemoryCookieStore(clock: clock)
  }

  /// `url` resolved against the page.
  func resolve(_ url: String) -> WebURL {
    WebURL(url, base: self.url)!
  }

  /// The status of a request from this page to `url`: same-site when their sites are equal.
  func sameSiteStatus(of url: WebURL) -> SameSiteStatus {
    SameSiteStatus(url: url, siteForCookies: self.url.origin)
  }

  /// `document.cookie = text`, in this page or in a frame at `frame`.
  func setDocumentCookie(_ text: String, in frame: String? = nil) async throws {
    let request = documentRequest(frame)
    try await store.receive(setCookie: Self.isomorphic(text), for: request)
  }

  /// `document.cookie`, in this page or in a frame at `frame`.
  func documentCookie(in frame: String? = nil) async throws -> String {
    Self.text(try await store.cookieString(for: documentRequest(frame)))
  }

  /// A response to this page's `fetch` of `url` carrying `setCookies`, each read the way an HTTP
  /// response carries it (`SetCookieField`).
  func receive(_ setCookies: [String], from url: String) async throws {
    try await receive(bytes: setCookies.map(Self.isomorphic), from: url)
  }

  /// As `receive(_:from:)`, for `Set-Cookie` values that are already bytes in isomorphic strings.
  func receive(bytes setCookies: [String], from url: String) async throws {
    let request = httpRequest(resolve(url))
    for setCookie in setCookies {
      try await store.receive(setCookie: SetCookieField.received(setCookie), for: request)
    }
  }

  /// The `Cookie` header of this page's credentialed `fetch` of `url`, as bytes in an
  /// isomorphic string.
  func cookieHeader(for url: String) async throws -> String {
    try await store.cookieString(for: httpRequest(resolve(url)))
  }

  /// The value of `name` in a cookie string, or nil when it is not there.
  static func value(of name: String, in cookieString: String) -> String? {
    for pair in cookieString.components(separatedBy: "; ") {
      guard let equals = pair.firstIndex(of: "=") else { continue }
      if pair[..<equals] == name { return String(pair[pair.index(after: equals)...]) }
    }
    return nil
  }

  /// The UTF-8 bytes of `text` as an isomorphic string.
  static func isomorphic(_ text: String) -> String {
    var string = ""
    string.unicodeScalars.append(contentsOf: text.utf8.map { Unicode.Scalar($0) })
    return string
  }

  /// The cookie's UTF-8 bytes, with the first "ZZ" replaced by `rawBytes`, as an isomorphic
  /// string: how `cookie.py` sends a cookie whose query had raw percent-escapes in place of
  /// "ZZ", since wptserve percent-decodes the query into bytes.
  static func withRawBytes(_ cookie: String, _ rawBytes: [UInt8]) -> String {
    let isomorphic = isomorphic(cookie)
    guard !rawBytes.isEmpty, let range = isomorphic.range(of: "ZZ") else { return isomorphic }

    var raw = ""
    raw.unicodeScalars.append(contentsOf: rawBytes.map { Unicode.Scalar($0) })
    return isomorphic.replacingCharacters(in: range, with: raw)
  }

  /// An isomorphic string's bytes decoded as UTF-8, with replacement characters.
  static func text(_ isomorphic: String) -> String {
    let bytes = isomorphic.unicodeScalars.map { UInt8(truncatingIfNeeded: $0.value) }
    return String(decoding: bytes, as: UTF8.self)
  }

  private func documentRequest(_ frame: String?) -> CookieRequest {
    let document = frame.map(resolve) ?? url
    return CookieRequest(url: document, sameSiteStatus: sameSiteStatus(of: document), api: .nonHTTP)
  }

  private func httpRequest(_ target: WebURL) -> CookieRequest {
    CookieRequest(url: target, sameSiteStatus: sameSiteStatus(of: target))
  }
}
