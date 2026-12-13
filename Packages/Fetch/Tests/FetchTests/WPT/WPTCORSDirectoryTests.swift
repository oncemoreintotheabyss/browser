import Foundation
import Testing

@testable import Fetch

/// web-platform-tests' `cors/` files that call only `fetch()`, ported from their scripts at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, against wptserve's own
/// `cors/resources/preflight.py` and `expose-headers.py`: `cors-safelisted-request-header.any.js`
/// and `access-control-expose-headers-parsing.window.js`.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTCORSDirectoryTests {
  /// What `encodeURIComponent` leaves as it is.
  static let unreserved = CharacterSet(
    charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")

  static func page(_ name: String) throws -> WPTPage {
    try WPTPage("/cors/" + name, server: try #require(WPTServer.current))
  }

  /// `cors-safelisted-request-header.any.js`: a cross-origin `POST` with one header, which
  /// either goes without a preflight or needs one that `preflight.py` refuses.
  @Test func safelistedRequestHeader() async throws {
    let page = try Self.page("cors-safelisted-request-header.any.html")
    let crossDomain = try #require(WPTServer.current).url("http", subdomain: "www1", path: "/cors/")
    var outcomes: [(name: String, passed: Bool)] = []
    for (name, value, expectsPreflight) in WPTCORSSafelistCases.all {
      let token = UUID().uuidString
      let headers = [(name: name, value: value)]
      let requestInit = WPTRequestInit(method: "POST", headers: headers, body: .text("data"))
      let url = crossDomain.serialized + "resources/preflight.py?token=" + token
      let response = await page.fetch(try #require(page.request(url, requestInit)))
      var wentAsExpected = response.isNetworkError
      if !expectsPreflight {
        let text = try await Self.text(response)
        wentAsExpected = text == "NO" && response.headerList.get("content-type") == "text/plain"
      }
      let check = WPTRequestInit(method: "POST", body: .text("data"))
      let checkURL = "resources/preflight.py?check&token=" + token
      let checked = await page.fetch(try #require(page.request(checkURL, check)))
      let preflighted = try await Self.text(checked) == (expectsPreflight ? "1" : "0")
      let title = (expectsPreflight ? "Preflight" : "No preflight") + " for {\""
        + name + "\":" + WPTCORSSafelistCases.jsonString(value) + "}"
      outcomes.append((title, wentAsExpected && preflighted))
    }
    try Ratchet(upstreamPath: "wpt/cors/cors-safelisted-request-header.any.js").check(outcomes)
  }

  /// `access-control-expose-headers-parsing.window.js`: each line of
  /// `resources/access-control-expose-headers.json` sent by `expose-headers.py` from the
  /// `élève` subdomain, and whether it exposes `BB-8`.
  @Test func exposeHeadersParsing() async throws {
    let page = try Self.page("access-control-expose-headers-parsing.window.html")
    let data = await page.fetch(
      try #require(page.request("resources/access-control-expose-headers.json")))
    let body = try await data.body?.allBytes() ?? []
    let cases = try? JSONDecoder().decode([ExposeCase].self, from: Data(body))
    var outcomes = [(name: "Loading JSON…", passed: cases != nil)]
    for exposeCase in cases ?? [] {
      let encoded = try #require(
        exposeCase.input.addingPercentEncoding(withAllowedCharacters: Self.unreserved))
      let relative = try #require(page.request("resources/expose-headers.py?expose=" + encoded))
      let url = relative.url.serialized.replacing("://", with: "://élève.", maxReplacements: 1)
      let response = await page.fetch(try #require(page.request(url)))
      let headers = response.headerList
      let passed =
        !response.isNetworkError && headers.get("content-language") == "mkay"
        && headers.get("bb-8") == (exposeCase.exposed ? "hey" : nil)
      outcomes.append(("Parsing: " + encoded, passed))
    }
    try Ratchet(upstreamPath: "wpt/cors/access-control-expose-headers-parsing.window.js")
      .check(outcomes)
  }

  /// One entry of `access-control-expose-headers.json`.
  struct ExposeCase: Decodable {
    let input: String
    let exposed: Bool
  }

  /// The body as text, `nil` for a network error or a body that fails.
  static func text(_ response: Response) async throws -> String? {
    guard !response.isNetworkError, let bytes = try? await response.body?.allBytes() else {
      return nil
    }

    return String(decoding: bytes, as: UTF8.self)
  }
}
