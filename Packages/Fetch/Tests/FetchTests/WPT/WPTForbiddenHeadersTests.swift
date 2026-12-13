import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/request-forbidden-headers.any.js`, ported from its
/// script at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: a forbidden request-header given
/// to `fetch()` never reaches the server with its value, and a method override naming a
/// permitted method does. `WPTRequestInit` drops forbidden headers as the `Request`
/// constructor's `Headers` does; what `inspect-headers.py` echoes is read from the last request
/// `FixtureNetwork` received.
@Suite struct WPTForbiddenHeadersTests {
  static let forbiddenHeaders = [
    ("Accept-Charset", "utf-8"), ("Accept-Encoding", ""),
    ("Access-Control-Request-Headers", ""), ("Access-Control-Request-Method", ""),
    ("Connection", "close"), ("Content-Length", "42"), ("Cookie", "cookie=none"),
    ("Cookie2", "cookie2=none"), ("Date", "Wed, 04 May 1988 22:22:22 GMT"), ("DNT", "4"),
    ("Expect", "100-continue"), ("Host", "http://wrong-host.com"),
    ("Keep-Alive", "timeout=15"), ("Origin", "http://wrong-origin.com"),
    ("Referer", "http://wrong-referer.com"), ("TE", "trailers"), ("Trailer", "Accept"),
    ("Transfer-Encoding", "chunked"), ("Upgrade", "HTTP/2.0"), ("Via", "1.1 nowhere.com"),
    ("Proxy-", "value"), ("Proxy-Test", "value"), ("Sec-", "value"), ("Sec-Test", "value"),
  ]

  static let forbiddenMethods = [
    "TRACE", "TRACK", "CONNECT", "trace", "track", "connect", "trace,", "GET,track ", " connect",
  ]

  static let overrideHeaders = [
    "x-http-method-override", "x-http-method", "x-method-override", "X-HTTP-METHOD-OVERRIDE",
    "X-HTTP-METHOD", "X-METHOD-OVERRIDE",
  ]

  static let permittedValues = ["GETTRACE", "GET", "\",TRACE\","]

  @Test func requestForbiddenHeaders() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for (name, value) in Self.forbiddenHeaders {
      let sent = try await Self.sent(name, value)
      outcomes.append(("\(name) is a forbidden request header", sent != nil && sent != value))
    }
    for method in Self.forbiddenMethods {
      for name in Self.overrideHeaders {
        let sent = try await Self.sent(name, method)
        outcomes.append(
          ("header \(name) is forbidden to use value \(method)", sent != nil && sent != method))
      }
    }
    for value in Self.permittedValues {
      for name in Self.overrideHeaders {
        let sent = try await Self.sent(name, value)
        outcomes.append(("header \(name) is allowed to use value \(value)", sent == value))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/request-forbidden-headers.any.js")
      .check(outcomes)
  }

  /// `fetch()` of `inspect-headers.py` with the header `name: value`: what the server got
  /// for `name` (`.some(nil)` for nothing) after a basic 200, `nil` for anything else.
  static func sent(_ name: String, _ value: String) async throws -> String?? {
    let page = WPTPage(WPTBasicTests.directory + "request-forbidden-headers.any.html")
    let url = WPTBasicTests.resources + "inspect-headers.py?headers=" + name
    let requestInit = WPTRequestInit(headers: [(name, value)])
    let response = await page.fetch(try #require(page.request(url, requestInit)))
    guard response.status == 200, response.type == .basic else { return nil }
    return .some(page.network.requests.last?.headerList.get(name))
  }
}
