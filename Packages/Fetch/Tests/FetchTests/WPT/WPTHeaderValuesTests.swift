import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/headers/` files about what header values reach the server,
/// ported from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78:
/// `header-values-normalize.any.js`, `header-values.any.js`, and
/// `header-values-last-event-id.any.js`, against wptserve's own handlers. Their
/// `XMLHttpRequest` subtests are not run: that is XHR's binding, not Fetch.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTHeaderValuesTests {
  /// The page the tests run in.
  static func page(_ file: String) throws -> WPTPage {
    try WPTPage("/fetch/api/headers/\(file).any.html", server: try #require(WPTServer.current))
  }

  /// What `encodeURI` makes of a value below U+0080 that it escapes.
  static func encodedURI(_ value: String) -> String {
    value.unicodeScalars.map { scalar in
      scalar.value <= 0x20 ? "%" + String(format: "%02X", scalar.value) : String(scalar)
    }.joined()
  }

  /// `header-values-normalize.any.js`: leading and trailing HTTP whitespace is stripped, NUL
  /// is refused, and other control characters are sent as they are.
  @Test func headerValuesNormalize() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    // 0x0B and 0x0C are left out upstream (web-platform-tests/wpt#8372).
    for code in 0..<0x21 where code != 0x0B && code != 0x0C {
      let value = String(UnicodeScalar(UInt8(code)))
      let name = "fetch() with value \(Self.encodedURI(value))"
      outcomes.append((name, try await Self.normalizes(value)))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/headers/header-values-normalize.any.js")
      .check(outcomes)
  }

  /// Whether `value`, alone and in `x<value>` and `<value>x`, reaches `inspect-headers.py` as
  /// the test expects, or is refused when it is NUL.
  static func normalizes(_ value: String) async throws -> Bool {
    let page = try page("header-values-normalize")
    let url = "../resources/inspect-headers.py?headers=val1|val2|val3"
    let values = [("val1", value), ("val2", "x" + value), ("val3", value + "x")]
    if value == "\u{0}" {
      return values.allSatisfy { page.request(url, WPTRequestInit(headers: [$0])) == nil }
    }
    let stripped = " \t\n\r".contains(value) ? "" : value
    let expected = [stripped, "x" + stripped, stripped + "x"]
    let request = try #require(page.request(url, WPTRequestInit(headers: values)))
    let response = await page.fetch(request)
    return !response.isNetworkError
      && zip(values, expected).allSatisfy { header, expected in
        response.headerList.get("x-request-\(header.0)") == expected
      }
  }

  /// `header-values.any.js`: NUL, LF, and CR inside a value are refused, and every other byte
  /// reaches the server unchanged.
  @Test func headerValues() async throws {
    let page = try Self.page("header-values")
    var outcomes: [(name: String, passed: Bool)] = []
    for code in [0x00, 0x0A, 0x0D] {
      let value = "x\(UnicodeScalar(UInt8(code)))x"
      let refused = page.request("/", WPTRequestInit(headers: [("value-test", value)])) == nil
      outcomes.append(("fetch() with value \(Self.encodedURI(value)) needs to throw", refused))
    }
    let values = (0..<0x100).filter { ![0x00, 0x0A, 0x0D].contains($0) }.map {
      "x\(UnicodeScalar(UInt8($0)))x"
    }
    let names = values.indices.map { "val\($0)" }
    let url = "../resources/inspect-headers.py?headers=" + names.map { $0 + "|" }.joined()
    let headers = Array(zip(names, values))
    let response = await page.fetch(
      try #require(page.request(url, WPTRequestInit(headers: headers))))
    let echoed = zip(names, values).allSatisfy { name, value in
      response.headerList.get("x-request-\(name)") == value
    }
    outcomes.append(("fetch() with all valid values", !response.isNetworkError && echoed))
    try Ratchet(upstreamPath: "wpt/fetch/api/headers/header-values.any.js").check(outcomes)
  }

  /// `header-values-last-event-id.any.js`: a non-ASCII `Last-Event-ID` is sent byte for byte.
  @Test func lastEventID() async throws {
    let page = try Self.page("header-values-last-event-id")
    let value = "caf\u{C3}\u{A9}"
    let requestInit = WPTRequestInit(headers: [("Last-Event-ID", value), ("X-Test", value)])
    let url = "../resources/echo-header-bytes.py?headers=last-event-id|x-test"
    let response = await page.fetch(try #require(page.request(url, requestInit)))
    let body = (try? await response.body?.allBytes()) ?? []
    let passed = body == Array("last-event-id: 636166c3a9\nx-test: 636166c3a9".utf8)
    try Ratchet(upstreamPath: "wpt/fetch/api/headers/header-values-last-event-id.any.js")
      .check([
        ("fetch() sends the bytes of a non-ASCII Last-Event-ID header value unchanged", passed)
      ])
  }
}
