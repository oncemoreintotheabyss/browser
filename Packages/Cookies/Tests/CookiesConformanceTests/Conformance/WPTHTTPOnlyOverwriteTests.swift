import Cookies
import Testing

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/attributes/httponly-overwrite.https.window.js`. Each case is a list of the file's
/// steps: setting cookies through `/cookies/resources/cookie.py` (one response per step), and
/// checking the `Cookie` header a `fetch` of `/cookiestore/resources/cookie_helper.py` carries,
/// `document.cookie`, or `isHttpOnly`, which assigns `<name>=overwritten; Path=/` to
/// `document.cookie` and reports whether the header still holds another value. The page is at
/// `https://web-platform.test`.
struct WPTHTTPOnlyOverwriteTests {
  private enum Step {
    case set([String])
    case isHTTPOnly(Bool)
    case headerValue(String?)
    case documentValue(String?)
  }

  private struct Case {
    var title: String
    var suffix: String
    var steps: @Sendable (_ plain: String, _ httpOnly: String) -> [Step]
  }

  private static let cases = [
    Case(title: "A cookie set without HttpOnly is not http-only", suffix: "control1") {
      plain, _ in [.set([plain]), .isHTTPOnly(false)]
    },
    Case(title: "A cookie set with HttpOnly is http-only", suffix: "control2") {
      _, httpOnly in [.set([httpOnly]), .isHTTPOnly(true)]
    },
    Case(
      title: "Adding HttpOnly to a cookie with an unchanged value makes it http-only",
      suffix: "test1"
    ) { plain, httpOnly in
      [.set([plain]), .isHTTPOnly(false), .set([httpOnly]), .headerValue("1"), .isHTTPOnly(true)]
    },
    Case(
      title: "Removing HttpOnly from a cookie with an unchanged value makes it not http-only",
      suffix: "test2"
    ) { plain, httpOnly in
      [.set([httpOnly]), .isHTTPOnly(true), .set([plain]), .headerValue("1"), .isHTTPOnly(false)]
    },
    Case(title: "Adding HttpOnly through a second Set-Cookie in the same response", suffix: "test3")
    { plain, httpOnly in [.set([plain, httpOnly]), .headerValue("1"), .isHTTPOnly(true)] },
    Case(
      title: "Removing HttpOnly through a second Set-Cookie in the same response", suffix: "test4"
    ) { plain, httpOnly in [.set([httpOnly, plain]), .headerValue("1"), .isHTTPOnly(false)] },
    Case(
      title: "Adding HttpOnly to a cookie with an unchanged value hides it from document.cookie",
      suffix: "test5"
    ) { plain, httpOnly in
      [
        .set([plain]), .documentValue("1"), .set([httpOnly]), .headerValue("1"),
        .documentValue(nil),
      ]
    },
    Case(
      title:
        "Removing HttpOnly from a cookie with an unchanged value exposes it to document.cookie",
      suffix: "test6"
    ) { plain, httpOnly in
      [
        .set([httpOnly]), .documentValue(nil), .set([plain]), .headerValue("1"),
        .documentValue("1"),
      ]
    },
  ]

  @Test func overwrite() async throws {
    var outcomes: [Outcome] = []
    for testCase in Self.cases {
      outcomes.append(Outcome(name: testCase.title, passed: try await run(testCase)))
    }
    try WPTNotRunYetTests.check(
      outcomes, upstreamFile: "cookies/attributes/httponly-overwrite.https.window.js")
  }

  private func run(_ testCase: Case) async throws -> Bool {
    let page = WPTPage(
      "https://web-platform.test/cookies/attributes/httponly-overwrite.https.window.html")
    let name = "httponly-overwrite-\(testCase.suffix)"
    for step in testCase.steps("\(name)=1; Path=/", "\(name)=1; Path=/; HttpOnly") {
      guard try await passes(step, name: name, page: page) else { return false }
    }
    return true
  }

  private func passes(_ step: Step, name: String, page: WPTPage) async throws -> Bool {
    let helper = "/cookiestore/resources/cookie_helper.py"
    switch step {
    case .set(let cookies):
      try await page.receive(cookies, from: "/cookies/resources/cookie.py?set=")
      return true
    case .isHTTPOnly(let expected):
      try await page.setDocumentCookie("\(name)=overwritten; Path=/")
      let value = WPTPage.value(of: name, in: try await page.cookieHeader(for: helper))
      return (value != "overwritten") == expected
    case .headerValue(let expected):
      return WPTPage.value(of: name, in: try await page.cookieHeader(for: helper)) == expected
    case .documentValue(let expected):
      return WPTPage.value(of: name, in: try await page.documentCookie()) == expected
    }
  }
}
