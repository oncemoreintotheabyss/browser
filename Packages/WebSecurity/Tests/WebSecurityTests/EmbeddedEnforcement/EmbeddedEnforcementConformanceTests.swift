import Testing
import WebURL

@testable import WebSecurity

/// web-platform-tests' `content-security-policy/embedded-enforcement/` files whose subtests
/// are a `tests` array (`EmbeddedEnforcementPage`), each run as its page's helper would, with
/// the frame navigated by `EmbeddedEnforcementFrame`. Each file is reported under its own path.
@Suite struct EmbeddedEnforcementConformanceTests {
  static let subsumptionFiles = [
    "general", "hashes", "host_sources-hosts", "host_sources-paths", "host_sources-ports",
    "host_sources-protocols", "nonces", "none", "self", "source_list-wildcards", "strict_dynamic",
    "trusted_types.tentative", "unsafe_eval", "unsafe_hashes", "unsafe_inline",
  ].map { "\(EmbeddedEnforcementPage.directory)/subsumption_algorithm-\($0).html" }

  static let requiredCSPFiles = ["required_csp-header", "required_csp-header-crlf"]
    .map { "\(EmbeddedEnforcementPage.directory)/\($0).html" }

  static let cascadeFile = "\(EmbeddedEnforcementPage.directory)/required-csp-header-cascade.html"
  static let allowCSPFromFile = "\(EmbeddedEnforcementPage.directory)/allow_csp_from-header.html"

  static let paths = subsumptionFiles + requiredCSPFiles + [cascadeFile, allowCSPFromFile]

  static let responseURL = EmbeddedEnforcementPage.crossOrigin

  @Test(arguments: paths)
  func runsAFile(path: String) throws {
    let tests = try EmbeddedEnforcementPage(path: path).tests
    let outcomes: [Outcome] =
      switch path {
      case Self.cascadeFile: tests.map(Self.cascade)
      case Self.allowCSPFromFile: tests.map(Self.allowCSPFrom)
      case Self.requiredCSPFiles[0]: tests.flatMap(Self.requiredCSP)
      case Self.requiredCSPFiles[1]: tests.map(Self.requiredCSPWithCRLF)
      default: tests.map(Self.subsumption)
      }
    #expect(outcomes.isEmpty == false)
    try Ratchet(name: "wpt content-security-policy", suite: "wpt", path: path).check(outcomes)
  }

  /// The returned policies must subsume the required one, or the frame is blocked; a frame
  /// that loads runs its `<script nonce="abc">` (`support/echo-policy-multiple.py`).
  static func subsumption(_ test: [String: Any]) -> Outcome {
    let policies = ["returned_csp", "returned_csp_1", "returned_csp_2", "returned_csp_3"]
      .compactMap { test[$0] as? String }
    let reportOnly = (test["returned_csp_report_only"] as? String).map { [$0] } ?? []
    let frame = EmbeddedEnforcementFrame(
      attribute: test["required_csp"] as? String, responseURL: responseURL, policies: policies,
      reportOnlyPolicies: reportOnly)
    let expectsBlock = test["expected"] as? Bool ?? false
    let loads = !frame.isBlocked && frame.runsInlineScript(nonce: "abc")
    return Outcome(name: test["name"] as? String ?? "", passed: loads != expectsBlock)
  }

  /// `required_csp-header.html`: the header the frame's request carries, in each of its five
  /// ways of navigating the frame. Redirects carry the same header, and the last test changes
  /// the attribute and navigates again.
  static func requiredCSP(_ test: [String: Any]) -> [Outcome] {
    let name = test["name"] as? String ?? ""
    let expected = test["expected"] as? String
    let sent = EmbeddedEnforcementFrame(
      attribute: test["csp"] as? String, responseURL: EmbeddedEnforcementPage.sameOrigin
    ).requiredCSP
    let changed = EmbeddedEnforcementFrame(
      attribute: "default-src 'unsafe-inline'", responseURL: responseURL
    ).requiredCSP
    let prefixes = [
      "Test same origin: ", "Test same origin redirect: ", "Test cross origin redirect: ",
      "Test cross origin redirect of cross origin iframe: ",
    ]
    return prefixes.map { Outcome(name: $0 + name, passed: sent == expected) } + [
      Outcome(
        name: "Test Required-CSP value on `csp` change: " + name,
        passed: sent == expected && changed == "default-src 'unsafe-inline'")
    ]
  }

  static func requiredCSPWithCRLF(_ test: [String: Any]) -> Outcome {
    let sent = EmbeddedEnforcementFrame(
      attribute: test["csp"] as? String, responseURL: EmbeddedEnforcementPage.sameOrigin
    ).requiredCSP
    return Outcome(
      name: "Test CRLF: " + (test["name"] as? String ?? ""),
      passed: sent == test["expected"] as? String)
  }

  /// A same-origin frame with `csp1` frames another with `csp2` (none when empty); the two
  /// headers the server sees, in either order.
  static func cascade(_ test: [String: Any]) -> Outcome {
    let outer = EmbeddedEnforcementFrame(
      attribute: test["csp1"] as? String, responseURL: EmbeddedEnforcementPage.sameOrigin)
    let innerAttribute = (test["csp2"] as? String).flatMap { $0.isEmpty ? nil : $0 }
    let inner = EmbeddedEnforcementFrame(
      attribute: innerAttribute,
      container: (outer.requiredCSP, EmbeddedEnforcementPage.sameOrigin.origin),
      responseURL: EmbeddedEnforcementPage.sameOrigin)
    let sent = [outer.requiredCSP, inner.requiredCSP].map { $0 ?? "" }.sorted()
    let expected = [test["expected1"] as? String, test["expected2"] as? String]
      .map { $0 ?? "" }.sorted()
    return Outcome(
      name: "Test same origin: " + (test["name"] as? String ?? ""), passed: sent == expected)
  }

  /// `allow_csp_from-header.html`: a frame that loads runs its `<script nonce="123">` and loads
  /// `../../support/pass.png`; with `blockedURI` "inline", its script without a nonce is
  /// blocked.
  static func allowCSPFrom(_ test: [String: Any]) -> Outcome {
    let isCross = test["origin"] as? String == "cross-origin"
    let url = isCross ? responseURL : EmbeddedEnforcementPage.sameOrigin
    let frame = EmbeddedEnforcementFrame(
      attribute: test["csp"] as? String,
      responseURL: WebURL(
        "/\(EmbeddedEnforcementPage.directory)/support/echo-allow-csp-from.py", base: url)!,
      allowCSPFrom: test["allow_csp_from"] as? String)
    let expectsBlock = test["expected"] as? Bool ?? false
    let image = WebURL("/content-security-policy/support/pass.png", base: url)!
    var loads = !frame.isBlocked && frame.runsInlineScript(nonce: "123") && frame.loadsImage(image)
    if test["blockedURI"] as? String == "inline" {
      loads = loads && !frame.runsInlineScript(nonce: nil)
    }
    return Outcome(name: test["name"] as? String ?? "", passed: loads != expectsBlock)
  }
}
