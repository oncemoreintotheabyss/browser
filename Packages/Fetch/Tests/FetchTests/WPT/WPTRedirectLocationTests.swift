import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/redirect/redirect-location.any.js` and
/// `redirect-empty-location.any.js`, ported from their scripts at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78: a redirect with no, a valid, an invalid, or a
/// `data:` `Location`, in each redirect mode.
@Suite struct WPTRedirectLocationTests {
  static let resources = "/fetch/api/resources/"

  /// `redirect-location.any.js`, in upstream's order.
  @Test func redirectLocation() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for status in [301, 302, 303, 307, 308] {
      for testCase in LocationCase.cases(status: status) {
        outcomes.append((testCase.name, try await Self.run(testCase)))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-location.any.js").check(outcomes)
  }

  static func run(_ testCase: LocationCase) async throws -> Bool {
    let page = WPTPage("/fetch/api/redirect/redirect-location.any.html")
    var url = Self.resources + "redirect.py?redirect_status=\(testCase.status)"
    if let location = testCase.location {
      let encoded = location.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
      url += "&location=" + (encoded ?? location)
    }
    var request = try #require(page.request(url))
    request.redirectMode = testCase.mode
    let response = await page.fetch(request)
    if testCase.mode == .error || !testCase.shouldPass {
      return response.isNetworkError
    }
    if testCase.mode == .manual {
      return response.status == 0 && response.type == .opaqueRedirect
        && response.statusMessage.isEmpty && response.headerList.isEmpty
    }
    return response.status == testCase.expectedStatus
  }

  /// `redirect-empty-location.any.js`: a redirect whose `Location` is empty is an opaque
  /// redirect in "manual" mode and a network error in "follow" and "error" modes.
  @Test func redirectEmptyLocation() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    let url = Self.resources + "redirect-empty-location.py"
    let page = WPTPage("/fetch/api/redirect/redirect-empty-location.any.html")
    var manual = try #require(page.request(url))
    manual.redirectMode = .manual
    let response = await page.fetch(manual)
    outcomes.append(
      (
        "redirect response with empty Location, manual mode",
        response.type == .opaqueRedirect && response.status == 0
      ))
    for status in [301, 302, 303, 307, 308] {
      for mode in [RedirectMode.follow, .error] {
        var request = try #require(page.request(url + "?status=\(status)"))
        request.redirectMode = mode
        let response = await page.fetch(request)
        let name = "\(status) redirect response with empty Location, \(mode.rawValue) mode"
        outcomes.append((name, response.isNetworkError))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-empty-location.any.js")
      .check(outcomes)
  }
}

/// One `redirectLocationTest(...)` call of `redirect-location.any.js`.
struct LocationCase {
  static let validURL = "top.txt"
  static let invalidURL = "invalidurl:"
  static let dataURL = "data:text/plain;base64,cmVzcG9uc2UncyBib2R5"

  var description: String
  var location: String?
  var status: Int
  var expectedStatus: Int
  var mode: RedirectMode
  var shouldPass = true

  /// Upstream's calls for one status, in order.
  static func cases(status: Int) -> [LocationCase] {
    [
      LocationCase(description: "without location", status: status, mode: .follow),
      LocationCase(description: "without location", status: status, mode: .manual),
      LocationCase(
        description: "valid", location: validURL, status: status, expectedStatus: 200,
        mode: .follow),
      LocationCase(description: "valid", location: validURL, status: status, mode: .manual),
      LocationCase(description: "valid", location: validURL, status: status, mode: .error),
      LocationCase(
        description: "invalid", location: invalidURL, status: status, mode: .follow,
        shouldPass: false),
      LocationCase(description: "invalid", location: invalidURL, status: status, mode: .manual),
      LocationCase(description: "invalid", location: invalidURL, status: status, mode: .error),
      LocationCase(
        description: "data", location: dataURL, status: status, mode: .follow, shouldPass: false),
      LocationCase(description: "data", location: dataURL, status: status, mode: .manual),
      LocationCase(description: "data", location: dataURL, status: status, mode: .error),
    ]
  }

  init(
    description: String,
    location: String? = nil,
    status: Int,
    expectedStatus: Int? = nil,
    mode: RedirectMode,
    shouldPass: Bool = true
  ) {
    self.description = description
    self.location = location
    self.status = status
    self.expectedStatus = expectedStatus ?? status
    self.mode = mode
    self.shouldPass = shouldPass
  }

  /// Upstream's test name: `Redirect 301 in "follow" mode with valid location`.
  var name: String {
    let locationText = location == nil ? "without" : "with \(description)"
    return "Redirect \(status) in \"\(mode.rawValue)\" mode \(locationText) location"
  }
}
