import Cookies
import Testing

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`: the
/// `cookies/domain/` files.
///
/// Four of them get their cookies from the `Set-Cookie` headers of the test page's own response
/// (a `.headers` file beside it), then check the cookie in `document.cookie`, in a same-origin
/// `fetch` of `/cookies/resources/list.py`, and in one from `https://www1.web-platform.test`.
///
/// `domain-attribute-idn-host.sub.https.html` opens `support/idn-child.sub.https.html` on the
/// host `élève.web-platform.test` and runs its tests: each fetches `support/idn.py` once to get
/// a cookie whose `Domain` names that host in some form (as raw bytes), and once to read the
/// `Cookie` header, then reads `document.cookie`.
struct WPTDomainAttributeTests {
  private struct HeaderFile {
    var path: String
    var origin: String
    var cookies: [String]
    var name: String
    var value: String
    var label: String
    var isSentToSubdomain = true
  }

  private static let host = "web-platform.test"

  private static let headerFiles = [
    HeaderFile(
      path: "domain-attribute-host-with-and-without-leading-period.sub.https.html",
      origin: "https://\(host)",
      cookies: [
        "domain-attribute-host-with-and-without-leading-period=b; Path=/; Domain=.\(host)",
        "domain-attribute-host-with-and-without-leading-period=c; Path=/; Domain=\(host)",
      ],
      name: "domain-attribute-host-with-and-without-leading-period", value: "c",
      label: "Domain=.\(host) => Second value"),
    HeaderFile(
      path: "domain-attribute-host-with-leading-period.sub.https.html", origin: "https://\(host)",
      cookies: ["domain-attribute-host-with-leading-period=b; Path=/; Domain=.\(host)"],
      name: "domain-attribute-host-with-leading-period", value: "b", label: "Domain=.\(host) =>"),
    HeaderFile(
      path: "domain-attribute-matches-host.sub.https.html", origin: "https://\(host)",
      cookies: ["domain-attribute-matches-host=b; Path=/; Domain=\(host)"],
      name: "domain-attribute-matches-host", value: "b", label: "Domain=\(host) =>"),
    HeaderFile(
      path: "domain-attribute-missing.sub.html", origin: "http://\(host)",
      cookies: ["domain-attribute-missing=b; Path=/"], name: "domain-attribute-missing",
      value: "b", label: "No domain attribute =>", isSentToSubdomain: false),
  ]

  @Test func headerFiles() async throws {
    for file in Self.headerFiles {
      let page = WPTPage("\(file.origin)/cookies/domain/\(file.path)")
      try await page.receive(file.cookies, from: page.url.serialized)
      let document = try await page.documentCookie()
      let sameOrigin = try await page.cookieHeader(for: "/cookies/resources/list.py")
      let subdomain = try await page.cookieHeader(
        for: "https://www1.\(Self.host)/cookies/resources/list.py")
      let subdomainValue = file.isSentToSubdomain ? file.value : nil
      let outcomes = [
        Outcome(
          name: "\(file.label) available via `document.cookie`",
          passed: WPTPage.value(of: file.name, in: document) == file.value),
        Outcome(
          name: "\(file.label) sent with same-origin requests.",
          passed: WPTPage.value(of: file.name, in: sameOrigin) == file.value),
        Outcome(
          name:
            "\(file.label) \(file.isSentToSubdomain ? "" : "not ")sent with subdomain requests.",
          passed: WPTPage.value(of: file.name, in: subdomain) == subdomainValue),
      ]
      try WPTNotRunYetTests.check(outcomes, upstreamFile: "cookies/domain/\(file.path)")
    }
  }

  /// One of `idn.py`'s cookies: its name, the bytes `Domain=` is followed by before the host,
  /// and whether it is set.
  private struct IDNCase {
    var title: String
    var name: String
    var domain: [UInt8]
    var isSet = false
  }

  private static let idnCases = [
    IDNCase(title: "UTF8-encoded IDN in domain attribute", name: "utf8", domain: utf8("élève.")),
    IDNCase(
      title: "UTF8-encoded IDN with non-ASCII dot in domain attribute", name: "utf8-dot",
      domain: utf8("élève。")),
    IDNCase(
      title: "wrong UTF8-encoded IDN in domain attribute", name: "wrong-utf8",
      domain: utf8("ÿlève.")),
    IDNCase(
      title: "punycode IDN in domain attribute", name: "punycode", domain: utf8("xn--lve-6lad."),
      isSet: true),
    IDNCase(
      title: "wrong punycode IDN in domain attribute", name: "wrong-punycode",
      domain: utf8("xn--lve-6la7i.")),
    IDNCase(
      title: "IDN with invalid UTF-8 bytes in domain attribute", name: "invalid-byte",
      domain: utf8("élève") + [0xFF] + utf8(".")),
  ]

  private static func utf8(_ text: String) -> [UInt8] {
    Array(text.utf8)
  }

  @Test func idnHost() async throws {
    var outcomes: [Outcome] = []
    for testCase in Self.idnCases {
      let page = WPTPage(
        "https://xn--lve-6lad.\(Self.host)/cookies/domain/support/idn-child.sub.https.html")
      let name = testCase.name
      let setCookie =
        WPTPage.isomorphic("\(name)=set;Domain=")
        + String(String.UnicodeScalarView(testCase.domain.map { Unicode.Scalar($0) }))
        + Self.host
      try await page.receive(bytes: [setCookie], from: "idn.py?set-\(name)&host=\(Self.host)")
      let header = try await page.cookieHeader(for: "idn.py?get&host=\(Self.host)")
      let document = try await page.documentCookie()
      let expected = testCase.isSet ? "\(name)=set" : ""
      outcomes.append(
        Outcome(name: testCase.title, passed: header == expected && document == expected))
    }
    try WPTNotRunYetTests.check(
      outcomes, upstreamFile: "cookies/domain/domain-attribute-idn-host.sub.https.html")
  }
}
