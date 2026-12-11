import Testing
import WebURL

@testable import Fetch

/// `fetch/api/request/request-bad-port.any.js` at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78. Its PAC file sends every request to wptserve, so a
/// port that is not bad gets `/common/blank.html` (here the `FixtureNetwork`, which ignores the
/// host and port, stands in for that proxy). Each request is `fetch(url, {mode: "no-cors"})`
/// from the test page; a bad port must reject.
@Suite struct WPTBadPortTests {
  static let proxiedHost = "bad-port.wpt"

  /// `BLOCKED_PORTS_LIST`, in the file's order.
  static let blockedPorts = [
    0, 1, 7, 9, 11, 13, 15, 17, 19, 20, 21, 22, 23, 25, 37, 42, 43, 53, 69, 77, 79, 87, 95, 101,
    102, 103, 104, 109, 110, 111, 113, 115, 117, 119, 123, 135, 137, 139, 143, 161, 179, 389,
    427, 465, 512, 513, 514, 515, 526, 530, 531, 532, 540, 548, 554, 556, 563, 587, 601, 636,
    989, 990, 993, 995, 1719, 1720, 1723, 2049, 3659, 4045, 4190, 5060, 5061, 6000, 6566, 6665,
    6666, 6667, 6668, 6669, 6679, 6697, 10080,
  ]

  @Test func badPorts() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    let allowed = try await Self.fetch(port: 30303)
    outcomes.append(
      (
        "Request on a port that is not bad should succeed through the proxy.",
        !allowed.isNetworkError && allowed.type == .opaque
      ))
    for port in Self.blockedPorts {
      let response = try await Self.fetch(port: port)
      outcomes.append(
        ("Request on bad port \(port) should throw TypeError.", response.isNetworkError))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/request/request-bad-port.any.js").check(outcomes)
  }

  static func fetch(port: Int) async throws -> Response {
    let page = WPTPage("/fetch/api/request/request-bad-port.any.html")
    let url = "http://\(proxiedHost):\(port)/common/blank.html"
    let request = try #require(page.request(url, mode: .noCORS))
    return await page.fetch(request)
  }
}
