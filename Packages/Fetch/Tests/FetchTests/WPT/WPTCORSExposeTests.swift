import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/cors/` files on which response headers a CORS filtered
/// response shows, ported from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78:
/// `cors-expose-star.sub.any.js` and `cors-filtering.sub.any.js`. The server side is `top.txt`
/// with `WPTPipe`.
@Suite struct WPTCORSExposeTests {
  static let directory = "/fetch/api/cors/"
  static let url = WPTCORSTests.originWithDifferentPort + directory + "../resources/top.txt"

  /// `cors-expose-star.sub.any.js`: `Access-Control-Expose-Headers: *` exposes every name
  /// but `Set-Cookie` without credentials, and only the name `*` with them.
  @Test func corsExposeStar() async throws {
    let shared =
      "?pipe=header(Access-Control-Expose-Headers,*)|header(Test,X)|header(Set-Cookie,X)"
      + "|header(*,whoa)|"
    let credentialed =
      "header(Access-Control-Allow-Origin,\(WPTPage.origin))"
      + "|header(Access-Control-Allow-Credentials,true)"
    let several =
      "header(Access-Control-Allow-Origin,*)|header(Access-Control-Expose-Headers,set-cookie\\,*)"
    let outcomes = [
      (
        "Basic Access-Control-Expose-Headers: * support",
        try await Self.exposes(
          shared + "header(Access-Control-Allow-Origin,*)", test: "X", contentType: nil)
      ),
      (
        "* for credentialed fetches only matches literally",
        try await Self.exposes(
          shared + credentialed, test: nil, contentType: "text/plain", credentials: .include)
      ),
      (
        "* can be one of several values",
        try await Self.exposes(shared + several, test: "X", contentType: nil)
      ),
    ]
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-expose-star.sub.any.js").check(outcomes)
  }

  /// Whether a CORS 200 shows `Test` as `test`, no `Set-Cookie`, `*` as `whoa`, and, when
  /// given, `Content-Type` as `contentType`.
  static func exposes(
    _ query: String,
    test: String?,
    contentType: String?,
    credentials: CredentialsMode = .sameOrigin
  ) async throws -> Bool {
    let response = try await fetch(query, credentials: credentials, page: "cors-expose-star")
    let headers = response.headerList
    return response.status == 200 && response.type == .cors && headers.get("test") == test
      && headers.get("set-cookie") == nil && headers.get("*") == "whoa"
      && (contentType == nil || headers.get("content-type") == contentType)
  }

  /// `cors-filtering.sub.any.js`: which response headers a CORS filtered response keeps, with
  /// and without `Access-Control-Expose-Headers` naming them.
  @Test func corsFiltering() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for (name, value, isFiltered) in Self.filterCases {
      let query =
        "?pipe=header(\(name),\(Self.encoded(value)))|header(Access-Control-Allow-Origin,*)"
      let response = try await Self.fetch(query, page: "cors-filtering")
      outcomes.append(
        ("CORS filter on \(name) header", Self.shows(response, name, value, isFiltered)))
    }
    for (name, value, isForbidden, withCredentials) in Self.exposeCases {
      let query =
        "?pipe=header(\(name),\(Self.encoded(value)))|"
        + "header(Access-Control-Allow-Origin, \(WPTPage.origin))"
        + "header(Access-Control-Allow-Credentials, true)"
        + "header(Access-Control-Expose-Headers,\(name))"
      let credentials: CredentialsMode = withCredentials ? .include : .omit
      let response = try await Self.fetch(query, credentials: credentials, page: "cors-filtering")
      let title =
        "CORS filter on \(name) header, header is \(isForbidden ? "forbidden" : "exposed")"
        + (withCredentials ? "(credentials = include)" : "")
      outcomes.append((title, Self.shows(response, name, value, isForbidden)))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-filtering.sub.any.js").check(outcomes)
  }

  static let filterCases = [
    ("Cache-Control", "no-cache", false), ("Content-Language", "fr", false),
    ("Content-Type", "text/html", false), ("Expires", "04 May 1988 22:22:22 GMT", false),
    ("Last-Modified", "04 May 1988 22:22:22 GMT", false), ("Pragma", "no-cache", false),
    ("Content-Length", "3", false), ("Age", "27", true), ("Server", "wptServe", true),
    ("Warning", "Mind the gap", true), ("Set-Cookie", "name=value; max-age=0", true),
    ("Set-Cookie2", "name=value; max-age=0", true),
  ]

  static let exposeCases = [
    ("Age", "27", false, false), ("Server", "wptServe", false, false),
    ("Warning", "Mind the gap", false, false),
    ("Set-Cookie", "name=value; max-age=0", true, false),
    ("Set-Cookie2", "name=value; max-age=0", true, false),
    ("Set-Cookie", "name=value; max-age=0", true, true),
    ("Set-Cookie2", "name=value; max-age=0", true, true),
  ]

  /// Whether a CORS 200 shows `name` as `value`, or, when `isHidden`, not at all.
  static func shows(_ response: Response, _ name: String, _ value: String, _ isHidden: Bool)
    -> Bool
  {
    guard response.status == 200, response.type == .cors else { return false }
    let shown = response.headerList.get(name)
    return isHidden ? shown == nil : shown == value
  }

  /// `encodeURIComponent`.
  static func encoded(_ value: String) -> String {
    let unreserved = CharacterSet(
      charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")
    return value.addingPercentEncoding(withAllowedCharacters: unreserved) ?? value
  }

  static func fetch(
    _ query: String,
    credentials: CredentialsMode = .sameOrigin,
    page name: String
  ) async throws -> Response {
    let page = WPTPage(directory + name + ".sub.any.html")
    var request = try #require(page.request(url + query))
    request.credentialsMode = credentials
    return await page.fetch(request)
  }
}
