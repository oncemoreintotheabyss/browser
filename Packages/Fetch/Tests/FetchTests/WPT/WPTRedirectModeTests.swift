import Testing
import WebURL

@testable import Fetch

/// `fetch/api/redirect/redirect-mode.any.js` at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78: every redirect status in every redirect mode, from
/// the same and from another origin, in "cors" and "no-cors" mode. Its last test needs
/// `/common/redirect.py` and a CORS error and is not ported.
@Suite struct WPTRedirectModeTests {
  @Test func redirectMode() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for origin in ["same-origin", "cross-origin"] {
      for status in [301, 302, 303, 307, 308] {
        for redirectMode in [RedirectMode.error, .manual, .follow] {
          for mode in [RequestMode.cors, .noCORS] {
            let passed = try await Self.run(
              origin: origin, status: status, redirectMode: redirectMode, mode: mode)
            let name =
              "\(origin) redirect \(status) in \(redirectMode.rawValue) redirect and \(mode.rawValue) mode"
            outcomes.append((name, passed))
          }
        }
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-mode.any.js").check(outcomes)
  }

  static func run(
    origin: String,
    status: Int,
    redirectMode: RedirectMode,
    mode: RequestMode
  ) async throws -> Bool {
    let page = WPTPage("/fetch/api/redirect/redirect-mode.any.html")
    let host = origin == "cross-origin" ? WPTPage.remoteOrigin : WPTPage.origin
    let url =
      host + "/fetch/api/resources/redirect.py?redirect_status=\(status)&location=cors-top.txt"
    var request = try #require(page.request(url, mode: mode))
    request.redirectMode = redirectMode
    let response = await page.fetch(request)
    let isCrossOrigin = origin == "cross-origin"
    if redirectMode == .error || (mode == .noCORS && redirectMode != .follow && isCrossOrigin) {
      return response.isNetworkError
    }
    if redirectMode == .manual {
      return response.status == 0 && response.type == .opaqueRedirect
        && response.statusMessage.isEmpty && response.url?.serialized == url
    }
    if mode != .noCORS || !isCrossOrigin {
      let path = response.url.map { $0.path.serialized } ?? ""
      return path.hasSuffix("cors-top.txt") && response.status == 200
    }
    return response.type == .opaque
  }
}
