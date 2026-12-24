import Foundation
import Testing
import WPTPageFetching
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/cross-origin-resource-policy/` files that only call `fetch()`,
/// ported from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: `fetch.any.js`,
/// `fetch.https.any.js`, `syntax.any.js`, and `scheme-restriction.any.js`, against wptserve's
/// `resources/hello.py` and `resources/redirect.py`.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTCrossOriginResourcePolicyTests {
  static let path = "/fetch/cross-origin-resource-policy/"

  /// wptserve's origins the files use, each serialized with this directory's path.
  struct Origins {
    let server: WPTServer
    /// `not-web-platform.test`, `{{hosts[alt][]}}`.
    let alternateHost: String

    init() throws {
      server = try #require(WPTServer.current)
      alternateHost = try #require(server.alternateHosts["alt"])
    }

    func url(_ scheme: String, subdomain: String? = nil, host: String? = nil) throws -> String {
      try server.url(scheme, subdomain: subdomain, host: host, path: path).serialized
    }

    /// The main host on the second `http` port: same site, another origin.
    func otherPort() throws -> String {
      let port = try #require(server.ports["http"]?.dropFirst().first)
      return "http://\(server.browserHost):\(port)\(path)"
    }
  }

  /// Whether `fetch(url, {mode})` from `page` succeeded, with "hello" as its body when
  /// `readsBody` (a "cors" response's body can be read).
  static func loads(
    _ page: WPTPage,
    _ url: String,
    mode: RequestMode = .noCORS,
    readsBody: Bool = false
  ) async throws -> Bool {
    let response = await page.fetch(try #require(page.request(url, mode: mode)))
    guard !response.isNetworkError else { return false }
    guard readsBody else { return true }
    return try await response.body?.allBytes() == Array("hello".utf8)
  }

  static func hello(_ base: String, _ policy: String) -> String {
    base + "resources/hello.py?corp=" + policy
  }

  /// The subtests `fetch.any.js` and `fetch.https.any.js` share, from a page at `local`
  /// against `notSameSite`, in their order.
  static func sharedCases(_ page: WPTPage, local: String, notSameSite: String) async throws
    -> [(name: String, passed: Bool)]
  {
    let header = "a 'Cross-Origin-Resource-Policy: "
    var outcomes: [(name: String, passed: Bool)] = []
    for policy in ["same-origin", "same-site"] {
      outcomes.append(
        (
          "Same-origin fetch with \(header)\(policy)' response header.",
          try await loads(
            page, "./resources/hello.py?corp=\(policy)", mode: .cors, readsBody: true)
        ))
    }
    for policy in ["same-origin", "same-site"] {
      outcomes.append(
        (
          "Cross-origin cors fetch with \(header)\(policy)' response header.",
          try await loads(page, hello(notSameSite, policy), mode: .cors, readsBody: true)
        ))
    }
    for policy in ["same-origin", "same-site"] {
      outcomes.append(
        (
          "Cross-origin no-cors fetch with \(header)\(policy)' response header.",
          try await !loads(page, hello(notSameSite, policy))
        ))
    }
    return outcomes
  }

  /// The redirect subtests both files end with.
  static func redirectCases(_ page: WPTPage, local: String, notSameSite: String) async throws
    -> [(name: String, passed: Bool)]
  {
    let prefix = "Cross-origin no-cors fetch with a 'Cross-Origin-Resource-Policy: same-origin' "
    let remote = hello(notSameSite, "same-origin")
    let final = hello(local, "same-origin")
    let toRemote =
      "resources/redirect.py?redirectTo=" + JavaScriptEscaping.encodeURIComponent(remote)
    let toLocal =
      notSameSite + "resources/redirect.py?redirectTo="
      + JavaScriptEscaping.encodeURIComponent(final)
    let fromPolicy =
      notSameSite + "resources/redirect.py?corp=same-origin&redirectTo="
      + JavaScriptEscaping.encodeURIComponent(final)
    let blocksRemote = try await !loads(page, toRemote)
    let loadsLocal = try await loads(page, toLocal)
    let loadsFinal = try await loads(page, final)
    let blocksPolicy = try await !loads(page, fromPolicy)
    return [
      (prefix + "response header after a redirection.", blocksRemote),
      (prefix + "response header after a cross-origin redirection.", loadsLocal),
      (prefix + "redirect response header.", loadsFinal && blocksPolicy),
    ]
  }

  /// `fetch.any.js`.
  @Test func fetchFile() async throws {
    let origins = try Origins()
    let local = try origins.url("http")
    let sameSite = try origins.otherPort()
    let notSameSite = try origins.url("http", host: origins.alternateHost)
    let https = try origins.url("https")
    let page = try WPTPage(Self.path + "fetch.any.html", server: origins.server)
    var outcomes = try await Self.sharedCases(page, local: local, notSameSite: notSameSite)
    let header = "a 'Cross-Origin-Resource-Policy: same-"
    let loadsSameSite = try await Self.loads(page, Self.hello(sameSite, "same-site"))
    let blocksSameOrigin = try await !Self.loads(page, Self.hello(sameSite, "same-origin"))
    outcomes += [
      (
        "Cross-scheme (HTTP to HTTPS) no-cors fetch to a same-site URL with \(header)site' "
          + "response header.", try await !Self.loads(page, Self.hello(https, "same-site"))
      ),
      (
        "Cross-origin no-cors fetch to a same-site URL with \(header)origin' response header.",
        try await !Self.loads(page, Self.hello(https, "same-origin"))
      ),
      (
        "Valid cross-origin no-cors fetch with \(header)site' response header.",
        loadsSameSite && blocksSameOrigin
      ),
    ]
    outcomes += try await Self.redirectCases(page, local: local, notSameSite: notSameSite)
    try Ratchet(upstreamPath: "wpt/fetch/cross-origin-resource-policy/fetch.any.js")
      .check(outcomes)
  }

  /// `fetch.https.any.js`: the same, from an `https` page.
  @Test func fetchHTTPSFile() async throws {
    let origins = try Origins()
    let local = try origins.url("https")
    let notSameSite = try origins.url("https", host: origins.alternateHost)
    let page = try WPTPage(
      Self.path + "fetch.https.any.html", server: origins.server, scheme: "https")
    var outcomes = try await Self.sharedCases(page, local: local, notSameSite: notSameSite)
    outcomes += try await Self.redirectCases(page, local: local, notSameSite: notSameSite)
    try Ratchet(upstreamPath: "wpt/fetch/cross-origin-resource-policy/fetch.https.any.js")
      .check(outcomes)
  }

  /// `syntax.any.js`: a value that is not exactly one of the three is ignored.
  @Test func syntax() async throws {
    let origins = try Origins()
    let url = try origins.url("http", subdomain: "www1") + "resources/hello.py?corp="
    let page = try WPTPage(Self.path + "syntax.any.html", server: origins.server)
    let values = [
      "same", "same, same-origin", "SAME-ORIGIN", "Same-Origin", "same-origin, <>",
      "same-origin, same-origin", "https://www.example.com",
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for value in values {
      outcomes.append(
        (
          "Parsing Cross-Origin-Resource-Policy: \(value)",
          try await Self.loads(page, url + JavaScriptEscaping.encodeURIComponent(value))
        ))
    }
    try Ratchet(upstreamPath: "wpt/fetch/cross-origin-resource-policy/syntax.any.js")
      .check(outcomes)
  }

  /// `scheme-restriction.any.js`.
  @Test func schemeRestriction() async throws {
    let origins = try Origins()
    let page = try WPTPage(Self.path + "scheme-restriction.any.html", server: origins.server)
    let url = try origins.url("https", subdomain: "www1") + "resources/hello.py?corp=same-site"
    let outcomes = [
      (
        "Cross-Origin-Resource-Policy: same-site blocks retrieving HTTPS from HTTP",
        try await !Self.loads(page, url)
      )
    ]
    try Ratchet(upstreamPath: "wpt/fetch/cross-origin-resource-policy/scheme-restriction.any.js")
      .check(outcomes)
  }
}
