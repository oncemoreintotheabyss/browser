import Foundation
import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/credentials/` files about an `Authorization` header the page
/// adds, ported from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, against
/// wptserve's `authentication.py`, `redirect.py`, and `dump-authorization-header.py`:
/// `authentication-basic.any.js` and `authentication-redirection.any.js`. Neither asks the
/// user for credentials.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTAuthenticationTests {
  static func basic(_ credentials: String) -> String {
    "Basic " + Data(credentials.utf8).base64EncodedString()
  }

  static func page(_ file: String) throws -> WPTPage {
    try WPTPage("/fetch/api/credentials/\(file)", server: try #require(WPTServer.current))
  }

  /// `authentication-basic.any.js`: the header is sent whatever the credentials mode; only the
  /// bogus one is answered 401.
  @Test func authenticationBasic() async throws {
    let page = try Self.page("authentication-basic.any.html")
    let cases: [(name: String, mode: CredentialsMode)] = [
      ("User-added Authorization header with include mode", .include),
      ("User-added Authorization header with same-origin mode", .sameOrigin),
      ("User-added Authorization header with omit mode", .omit),
      ("User-added bogus Authorization header with omit mode", .omit),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for (name, mode) in cases {
      let isBogus = name.contains("bogus")
      let authorization = Self.basic(isBogus ? "notuser:notpassword" : "user:password")
      var requestInit = WPTRequestInit(headers: [("Authorization", authorization)])
      requestInit.credentials = mode
      let request = try #require(
        page.request("../resources/authentication.py?realm=test", requestInit))
      let response = await page.fetch(request)
      let status = isBogus ? 401 : 200
      outcomes.append((name, response.status == status && response.type == .basic))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/credentials/authentication-basic.any.js")
      .check(outcomes)
  }

  /// `authentication-redirection.any.js`: the header survives a same-origin redirect and is
  /// removed on a cross-origin one.
  @Test func authenticationRedirection() async throws {
    let server = try #require(WPTServer.current)
    let page = try Self.page("authentication-redirection.any.html")
    let httpsOrigin = try server.url("https", path: "").origin.serialized
    let httpsRemoteOrigin = try server.url("https", subdomain: "www1", path: "").origin.serialized
    let dump = "/fetch/api/resources/dump-authorization-header.py"
    let redirect = "/fetch/api/resources/redirect.py?allow_headers=Authorization&location="
    let authorization = Self.basic("user:pass")
    let viaRemote = try await Self.dumped(
      page, httpsRemoteOrigin + redirect + Self.encoded(httpsRemoteOrigin + dump))
    let viaSameOrigin = try await Self.dumped(
      page, "/fetch/api/resources/redirect.py?location=" + Self.encoded(dump))
    let crossOrigin = try await Self.dumped(
      page,
      httpsRemoteOrigin + redirect + Self.encoded(httpsOrigin + dump + "?strip_auth_header=true"))
    try Ratchet(upstreamPath: "wpt/fetch/api/credentials/authentication-redirection.any.js")
      .check([
        (
          "getAuthorizationHeaderValue - no redirection",
          try await Self.dumped(page, dump) == authorization
        ),
        (
          "getAuthorizationHeaderValue - same origin redirection",
          viaSameOrigin == authorization && viaRemote == authorization
        ),
        ("getAuthorizationHeaderValue - cross origin redirection", crossOrigin == "none"),
      ])
  }

  /// What `dump-authorization-header.py` answers to a fetch of `url` with the test's header;
  /// nil for a network error.
  static func dumped(_ page: WPTPage, _ url: String) async throws -> String? {
    let requestInit = WPTRequestInit(headers: [("Authorization", basic("user:pass"))])
    let response = await page.fetch(try #require(page.request(url, requestInit)))
    guard !response.isNetworkError, let bytes = try? await response.body?.allBytes() else {
      return nil
    }
    return String(decoding: bytes, as: UTF8.self)
  }

  /// `encodeURIComponent`.
  static func encoded(_ text: String) -> String {
    let kept = CharacterSet(
      charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")
    return text.addingPercentEncoding(withAllowedCharacters: kept) ?? text
  }
}
