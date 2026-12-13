import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/request-headers.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: the `Origin`, `User-Agent`,
/// `Content-Length`, and `Content-Type` a request is sent with, for each method and kind of
/// body. Each JavaScript body is given as the bytes and type "extract a body" makes of it.
@Suite struct WPTRequestHeadersTests {
  typealias Body = WPTRequestInit.Body

  /// One `requestHeaders(...)` call: `contentLength` is `.some(nil)` for none, `nil` for not
  /// checked; `contentType` is what the server should get, and `isMultipart` checks only its
  /// start.
  struct Case {
    var name: String
    var method: String
    var body: Body?
    var hasOrigin: Bool
    var contentLength: String??
    var contentType: String?
    var isMultipart = false
  }

  static let text = Body.text("Request's body")
  static let formData = Body(
    bytes: Array("------formdata-wpt--\r\n".utf8),
    type: "multipart/form-data; boundary=----formdata-wpt")

  static func zeros(_ count: Int) -> Body { Body(bytes: Array(repeating: 0, count: count)) }

  static let cases =
    [
      Case(name: "GET", method: "GET", hasOrigin: false, contentLength: .some(nil)),
      Case(name: "HEAD", method: "HEAD", hasOrigin: false, contentLength: .some(nil)),
      Case(name: "PUT without body", method: "POST", hasOrigin: true, contentLength: "0"),
      Case(
        name: "PUT with body", method: "PUT", body: text, hasOrigin: true, contentLength: "14",
        contentType: text.type),
      Case(name: "POST without body", method: "POST", hasOrigin: true, contentLength: "0"),
      Case(
        name: "POST with text body", method: "POST", body: text, hasOrigin: true,
        contentLength: "14", contentType: text.type),
      Case(
        name: "POST with FormData body", method: "POST", body: formData, hasOrigin: true,
        contentType: "multipart/form-data; boundary=", isMultipart: true),
      Case(
        name: "POST with URLSearchParams body", method: "POST",
        body: Body(
          bytes: Array("name=value".utf8),
          type: "application/x-www-form-urlencoded;charset=UTF-8"),
        hasOrigin: true, contentLength: "10",
        contentType: "application/x-www-form-urlencoded;charset=UTF-8"),
      Case(
        name: "POST with Blob body", method: "POST", body: Body(bytes: Array("Test".utf8)),
        hasOrigin: true, contentLength: "4"),
    ] + bufferCases + [
      Case(
        name: "POST with Blob body with mime type", method: "POST",
        body: Body(bytes: Array("Test".utf8), type: "text/maybe"), hasOrigin: true,
        contentLength: "4", contentType: "text/maybe"),
      Case(name: "Chicken", method: "Chicken", hasOrigin: true, contentLength: .some(nil)),
      Case(
        name: "Chicken with body", method: "Chicken", body: text, hasOrigin: true,
        contentLength: "14", contentType: text.type),
    ]

  /// The `ArrayBuffer` and view bodies: their bytes, and no type.
  static let bufferCases = [
    ("ArrayBuffer", 4), ("Uint8Array", 4), ("Int8Array", 4), ("Float16Array", 2),
    ("Float32Array", 4), ("Float64Array", 8), ("DataView", 4),
  ].map { name, count in
    Case(
      name: "POST with \(name) body", method: "POST", body: zeros(count), hasOrigin: true,
      contentLength: .some(String(count)))
  }

  @Test func requestHeaders() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in Self.cases {
      outcomes.append(("Fetch with \(testCase.name)", try await Self.passes(testCase)))
    }
    for (method, mode) in Self.originCases {
      // Only a CORS-safelisted method in "cors" mode goes without `Origin`.
      let needsOrigin = !(method == "GET" && mode == .cors)
      let passed = try await Self.sendsOrigin(method: method, mode: mode, expected: needsOrigin)
      let needs = needsOrigin ? "needs" : "does not need"
      outcomes.append(
        ("Fetch with \(method) and mode \"\(mode.rawValue)\" \(needs) an Origin header", passed))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/request-headers.any.js").check(outcomes)
  }

  static func passes(_ testCase: Case) async throws -> Bool {
    let page = WPTPage(WPTBasicTests.directory + "request-headers.any.html")
    let url =
      WPTBasicTests.resources
      + "inspect-headers.py?headers=origin|user-agent|accept-charset|content-length|content-type"
    let requestInit = WPTRequestInit(method: testCase.method, body: testCase.body)
    let response = await page.fetch(try #require(page.request(url, requestInit)))
    let sent = try #require(page.network.requests.last).headerList
    let origin = testCase.hasOrigin ? WPTPage.origin : nil
    let contentType = sent.get("Content-Type")
    let isContentType =
      testCase.isMultipart
      ? contentType?.hasPrefix(testCase.contentType ?? "") == true
      : contentType == testCase.contentType
    return response.status == 200 && response.type == .basic
      && sent.contains("User-Agent") && sent.get("Origin") == origin
      && (testCase.contentLength.map { sent.get("Content-Length") == $0 } ?? true)
      && isContentType
  }

  /// The `requestOriginHeader(...)` calls: every one needs `Origin` but the first.
  static let originCases: [(String, RequestMode)] = [
    ("GET", .cors), ("POST", .sameOrigin), ("POST", .noCORS), ("PUT", .sameOrigin),
    ("TacO", .sameOrigin), ("TacO", .cors),
  ]

  /// `requestOriginHeader(...)`: whether a basic 200 came after sending `Origin` as expected.
  static func sendsOrigin(method: String, mode: RequestMode, expected: Bool) async throws -> Bool {
    let page = WPTPage(WPTBasicTests.directory + "request-headers.any.html")
    let url = WPTBasicTests.resources + "inspect-headers.py?headers=origin"
    let requestInit = WPTRequestInit(method: method, mode: mode)
    let response = await page.fetch(try #require(page.request(url, requestInit)))
    let sent = page.network.requests.last?.headerList.get("Origin")
    return response.status == 200 && response.type == .basic
      && sent == (expected ? WPTPage.origin : nil)
  }
}
