import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/cors/cors-redirect-credentials.any.js`, ported from its
/// script at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: a CORS request redirected to a
/// URL with a user name or a password is a network error, on every redirect status.
@Suite struct WPTCORSRedirectCredentialsTests {
  static let redirectPath = WPTCORSTests.resources + "redirect.py"
  static let preflightPath = WPTCORSTests.resources + "preflight.py"
  static let localRedirect = WPTPage.origin + redirectPath
  static let remoteRedirect = WPTCORSTests.originWithDifferentPort + redirectPath
  static let localLocation = WPTPage.origin + preflightPath
  static let remoteLocation = WPTCORSTests.originWithDifferentPort + preflightPath
  static let remoteLocation2 = WPTPage.remoteOrigin + preflightPath

  /// One `corsRedirectCredentials(...)` call, less its status.
  struct Case {
    var name: String
    var redirect: String
    var location: String
    var credentials: String
  }

  /// The calls each status makes, in upstream's order.
  static let cases: [Case] = {
    var cases = [
      Case(
        name: "from same origin to remote without user and password", redirect: localRedirect,
        location: remoteLocation, credentials: "")
    ]
    let targets = [
      ("from same origin to remote", localRedirect, remoteLocation),
      ("from remote to same origin", remoteRedirect, localLocation),
      ("from remote to same remote", remoteRedirect, remoteLocation),
      ("from remote to another remote", remoteRedirect, remoteLocation2),
    ]
    let credentials = [
      ("with user and password", "user:password"), ("with user", "user:"),
      ("with password", ":password"),
    ]
    for (description, redirect, location) in targets {
      for (credentialsDescription, userInfo) in credentials {
        cases.append(
          Case(
            name: "\(description) \(credentialsDescription)", redirect: redirect,
            location: location, credentials: userInfo))
      }
    }
    return cases
  }()

  @Test func corsRedirectCredentials() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for code in [301, 302, 303, 307, 308] {
      for testCase in Self.cases {
        let passed = try await Self.passes(testCase, status: code)
        outcomes.append(("Redirect \(code) \(testCase.name)", passed))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-redirect-credentials.any.js")
      .check(outcomes)
  }

  /// Without credentials the fetch resolves; with them it is a `TypeError`.
  static func passes(_ testCase: Case, status: Int) async throws -> Bool {
    let page = WPTPage(WPTCORSTests.directory + "cors-redirect-credentials.any.html")
    let location = testCase.location.replacing(
      "://", with: "://" + testCase.credentials + "@", maxReplacements: 1)
    let url = testCase.redirect + "?redirect_status=\(status)&location=" + location
    let response = await page.fetch(try #require(page.request(url)))
    return testCase.credentials.isEmpty ? !response.isNetworkError : response.isNetworkError
  }
}
