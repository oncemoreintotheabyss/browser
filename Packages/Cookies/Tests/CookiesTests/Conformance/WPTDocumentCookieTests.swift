import Cookies
import Testing

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`: two files that
/// only assign to and read `document.cookie`.
///
/// - `cookies/prefix/__host.explicit-path.https.window.js`: from a frame at
///   `https://web-platform.test/`, whose default cookie path is "/", a `__Host-` cookie is set
///   with and without a `Path` attribute and read back in the same frame. Its control case sets
///   a cookie without a prefix there and reads it in a frame at `/common/blank.html`.
/// - `cookies/set-and-delete-document-cookie.window.js`: a cookie set, then deleted with an
///   `expires` in the past, in a page at `http://web-platform.test`.
struct WPTDocumentCookieTests {
  private struct HostCase {
    var title: String
    var suffix: String
    var attributes: String
    var isStored: Bool
  }

  private static let hostCases = [
    HostCase(
      title: "CONTROL \"__Host-\" with an explicit Path of \"/\" is set", suffix: "withpath",
      attributes: "Secure; Path=/", isStored: true),
    HostCase(
      title: "\"__Host-\" without a Path attribute is not set", suffix: "nopath",
      attributes: "Secure", isStored: false),
    HostCase(
      title: "\"__Host-\" with an empty Path attribute is not set", suffix: "emptypath",
      attributes: "Secure; Path=", isStored: false),
    HostCase(
      title: "\"__Host-\" with a valueless Path attribute is not set", suffix: "barepath",
      attributes: "Secure; Path", isStored: false),
  ]

  @Test func hostExplicitPath() async throws {
    let page = "https://web-platform.test/cookies/prefix/__host.explicit-path.https.window.html"
    let control = WPTPage(page)
    try await control.setDocumentCookie("explicit-path-defaultpath=1", in: "/")
    let elsewhere = try await control.documentCookie(in: "/common/blank.html")
    var outcomes = [
      Outcome(
        name: "CONTROL a cookie set without a Path attribute here has a path of \"/\"",
        passed: WPTPage.value(of: "explicit-path-defaultpath", in: elsewhere) == "1")
    ]
    for testCase in Self.hostCases {
      let root = WPTPage(page)
      let name = "__Host-explicit-path-\(testCase.suffix)"
      try await root.setDocumentCookie("\(name)=1; \(testCase.attributes)", in: "/")
      let value = WPTPage.value(of: name, in: try await root.documentCookie(in: "/"))
      outcomes.append(Outcome(name: testCase.title, passed: (value == "1") == testCase.isStored))
    }
    try WPTNotRunYetTests.check(
      outcomes, upstreamFile: "cookies/prefix/__host.explicit-path.https.window.js")
  }

  /// A `single_test` file: its one subtest is named after the file's title.
  @Test func setAndDelete() async throws {
    let page = WPTPage(
      "http://web-platform.test/cookies/set-and-delete-document-cookie.window.html")
    try await page.setDocumentCookie("test=1")
    let afterSetting = try await page.documentCookie()
    try await page.setDocumentCookie("test=1; expires=Thu, 01 Jan 1970 00:00:00 GMT")
    let afterDeleting = try await page.documentCookie()
    let outcome = Outcome(
      name: "Deleting a cookie via a past expiration date via document.cookie",
      passed: afterSetting == "test=1" && afterDeleting.isEmpty)
    try WPTNotRunYetTests.check(
      [outcome], upstreamFile: "cookies/set-and-delete-document-cookie.window.js")
  }
}
