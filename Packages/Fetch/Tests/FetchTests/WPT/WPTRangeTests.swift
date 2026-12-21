import Foundation
import Testing
import WPTPageFetching

@testable import Fetch

/// web-platform-tests' `fetch/range/general.any.js`, ported from its script at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78, against wptserve's `long-wav.py` and
/// `stash-take.py`. The `Headers` guard subtests are checked through the header classes the
/// guards use.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTRangeTests {
  static let upstreamPath = "wpt/fetch/range/general.any.js"

  static func page() throws -> WPTPage {
    try WPTPage("/fetch/range/general.any.html", server: try #require(WPTServer.current))
  }

  /// `long-wav.py` on `origin` (the page's when nil), storing the `Accept-Encoding` it gets
  /// under `key`.
  static func wavURL(_ origin: String?, key: String) throws -> String {
    let path = "/fetch/range/resources/long-wav.py?accept-encoding-key=\(key)"
    return (origin ?? "") + path
  }

  @Test func range() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for guardType in ["none", "response", "request"] {
      let allowed =
        switch guardType {
        case "request": !Header(name: "Range", value: "foo").isForbiddenRequestHeader
        case "response": !Header.isForbiddenResponseName("Range")
        default: true
        }
      outcomes.append(("Range header setting allowed for guard type: \(guardType)", allowed))
    }
    let page = try Self.page()
    let noCORS = page.request("./", WPTRequestInit(headers: [("Range", "foo")], mode: .noCORS))
    outcomes.append(
      (
        "Privileged header not allowed for guard type: request-no-cors",
        noCORS?.headerList.contains("Range") == false
      ))
    outcomes.append(
      (
        "Fetch with range header will be sent with Accept-Encoding: identity",
        try await Self.sendsIdentity(page)
      ))
    let remote = try #require(WPTServer.current).url("http", subdomain: "www1", path: "")
    let remoteOrigin = remote.origin.serialized
    let unsafe = ["bytes=10-9", "bytes=-0", "bytes=\(Self.padded(11, 61))-\(Self.padded(111, 61))"]
    let safe = ["bytes=0-10", "bytes=0-", "bytes=\(Self.padded(11, 59))-\(Self.padded(111, 62))"]
    outcomes.append(
      (
        "Cross Origin Fetch with non safe range header",
        try await Self.outcomes(page, remoteOrigin, unsafe).allSatisfy(\.self)
      ))
    outcomes.append(
      (
        "Cross Origin Fetch with safe range header",
        try await Self.outcomes(page, remoteOrigin, safe).allSatisfy { !$0 }
      ))
    try Ratchet(upstreamPath: Self.upstreamPath).check(outcomes)
  }

  /// `number` with leading zeros, `width` digits in all, as the file writes its long ranges.
  static func padded(_ number: Int, _ width: Int) -> String {
    let digits = String(number)
    return String(repeating: "0", count: width - digits.count) + digits
  }

  /// Whether a same-origin fetch with each `Range` the file tries sends
  /// `Accept-Encoding: identity`, as `stash-take.py` reports it.
  static func sendsIdentity(_ page: WPTPage) async throws -> Bool {
    for range in ["bytes=0-10", "foo=0-10", "foo", ""] {
      let key = UUID().uuidString
      let requestInit = WPTRequestInit(headers: [("Range", range)])
      _ = await page.fetch(try #require(page.request(try wavURL(nil, key: key), requestInit)))
      let taken = await page.fetch(
        try #require(page.request("/fetch/range/resources/stash-take.py?key=\(key)")))
      let body = (try? await taken.body?.allBytes()) ?? []
      guard body == Array("\"identity\"".utf8) else { return false }
    }
    return true
  }

  /// For each `Range`, whether a fetch of `long-wav.py` on `origin` is a network error.
  static func outcomes(_ page: WPTPage, _ origin: String, _ ranges: [String]) async throws
    -> [Bool]
  {
    var errors: [Bool] = []
    for range in ranges {
      let url = try wavURL(origin, key: UUID().uuidString)
      let requestInit = WPTRequestInit(headers: [("Range", range)])
      errors.append(await page.fetch(try #require(page.request(url, requestInit))).isNetworkError)
    }
    return errors
  }
}
