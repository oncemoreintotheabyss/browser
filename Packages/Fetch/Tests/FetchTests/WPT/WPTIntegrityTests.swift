import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/integrity.sub.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: a fetch with integrity metadata succeeds
/// only when the body matches its strongest hashes, and never for an opaque response.
@Suite struct WPTIntegrityTests {
  static let topSHA256 = "sha256-KHIDZcXnR2oBHk9DrAA+5fFiR6JjudYjqoXtMR1zvzk="
  static let topSHA384 =
    "sha384-MgZYnnAzPM/MjhqfOIMfQK5qcFvGZsGLzx4Phd7/A8fHTqqLqXqKo8cNzY3xEPTL"
  static let topSHA512 =
    "sha512-D6yns0qxG0E7+TwkevZ4Jt5t7Iy3ugmAajG/dlf6Pado1JqTyneKXICDiqFIkLMRExgtvg8PlxbKTkYfRejSOg"
    + "=="
  static let topSHA512WrongPadding =
    "sha512-D6yns0qxG0E7+TwkevZ4Jt5t7Iy3ugmAajG/dlf6Pado1JqTyneKXICDiqFIkLMRExgtvg8PlxbKTkYfRejSOg"
  static let topSHA512Base64URL =
    "sha512-D6yns0qxG0E7-TwkevZ4Jt5t7Iy3ugmAajG_dlf6Pado1JqTyneKXICDiqFIkLMRExgtvg8PlxbKTkYfRejSOg"
    + "=="
  static let topSHA512Base64URLNoPadding =
    "sha512-D6yns0qxG0E7-TwkevZ4Jt5t7Iy3ugmAajG_dlf6Pado1JqTyneKXICDiqFIkLMRExgtvg8PlxbKTkYfRejSOg"
  static let invalidSHA256 = "sha256-dKUcPOn/AlUjWIwcHeHNqYXPlvyGiq+2dWOdFcE+24I="
  static let invalidSHA512 =
    "sha512-oUceBRNxPxnY60g/VtPCj2syT4wo4EZh2CgYdWy9veW8+OsReTXoh7dizMGZafvx9+QhMS39L/gIkxnPIn41Zg"
    + "=="

  static let path = "/fetch/api/resources/top.txt"
  static let url = path
  static let corsURL =
    "http://web-platform.test:8001" + path + "?pipe=header(Access-Control-Allow-Origin,*)"
  static let corsURL2 = WPTCORSTests.httpsOrigin + path

  /// One `integrity(...)` call.
  struct Case {
    var name: String
    var url = WPTIntegrityTests.url
    var integrity: String
    var mode: RequestMode?
    var shouldPass: Bool
  }

  static let cases = [
    Case(name: "Empty string integrity", integrity: "", shouldPass: true),
    Case(name: "SHA-256 integrity", integrity: topSHA256, shouldPass: true),
    Case(name: "SHA-384 integrity", integrity: topSHA384, shouldPass: true),
    Case(name: "SHA-512 integrity", integrity: topSHA512, shouldPass: true),
    Case(
      name: "SHA-512 integrity with missing padding", integrity: topSHA512WrongPadding,
      shouldPass: true),
    Case(
      name: "SHA-512 integrity base64url encoded", integrity: topSHA512Base64URL,
      shouldPass: true),
    Case(
      name: "SHA-512 integrity base64url encoded with missing padding",
      integrity: topSHA512Base64URLNoPadding, shouldPass: true),
    Case(name: "Invalid integrity", integrity: invalidSHA256, shouldPass: false),
    Case(
      name: "Multiple integrities: valid stronger than invalid",
      integrity: invalidSHA256 + " " + topSHA384, shouldPass: true),
    Case(
      name: "Multiple integrities: invalid stronger than valid",
      integrity: invalidSHA512 + " " + topSHA384, shouldPass: false),
    Case(
      name: "Multiple integrities: invalid as strong as valid",
      integrity: invalidSHA512 + " " + topSHA512, shouldPass: true),
    Case(
      name: "Multiple integrities: both are valid", integrity: topSHA384 + " " + topSHA512,
      shouldPass: true),
    Case(
      name: "Multiple integrities: both are invalid",
      integrity: invalidSHA256 + " " + invalidSHA512, shouldPass: false),
    Case(name: "CORS empty integrity", url: corsURL, integrity: "", shouldPass: true),
    Case(name: "CORS SHA-512 integrity", url: corsURL, integrity: topSHA512, shouldPass: true),
    Case(
      name: "CORS invalid integrity", url: corsURL, integrity: invalidSHA512, shouldPass: false),
    Case(
      name: "Empty string integrity for opaque response", url: corsURL2, integrity: "",
      mode: .noCORS, shouldPass: true),
    Case(
      name: "SHA-* integrity for opaque response", url: corsURL2, integrity: topSHA512,
      mode: .noCORS, shouldPass: false),
  ]

  @Test func integrity() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in Self.cases {
      let page = WPTPage(WPTBasicTests.directory + "integrity.sub.any.html")
      var requestInit = WPTRequestInit(mode: testCase.mode ?? .cors)
      requestInit.integrity = testCase.integrity
      let response = await page.fetch(try #require(page.request(testCase.url, requestInit)))
      let passed: Bool
      if !testCase.shouldPass {
        passed = response.isNetworkError
      } else if testCase.mode == .noCORS {
        passed = response.status == 0 && response.type == .opaque
      } else {
        passed = response.status == 200
      }
      outcomes.append((testCase.name, passed))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/integrity.sub.any.js").check(outcomes)
  }
}
