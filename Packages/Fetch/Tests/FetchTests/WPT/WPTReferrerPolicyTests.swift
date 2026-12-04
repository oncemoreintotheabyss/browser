import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `referrer-policy/spec.src.json`, the data the generated
/// `referrer-policy/gen/` tests come from, evaluated for a `fetch()` subresource: for each
/// policy delivered by a `Referrer-Policy` header (or none), page scheme, target origin, and
/// redirection, the expectation of the last matching "override" expansion, else the last
/// matching "default" one, is checked against the `Referer` the final request carried.
///
/// Not covered: the legacy `<meta>` values and `rel=noreferrer` (HTML's), and the
/// "keep-scheme", "swap-scheme", and "downgrade" redirections, which only appear in
/// exclusions for other subresources.
@Suite struct WPTReferrerPolicyTests {
  static let upstreamPath = "wpt/referrer-policy/spec.src.json"
  static let redirections = ["no-redirect", "keep-origin", "swap-origin"]
  static let origins = ["same-http", "same-https", "cross-http", "cross-https"]

  @Test func referrerPolicies() async throws {
    let expansions = try Self.expansions()
    let policies: [String?] = [nil] + ReferrerPolicy.allCases.filter { $0 != .none }.map(\.rawValue)
    var outcomes: [(name: String, passed: Bool)] = []
    for policy in policies {
      for scheme in ["http", "https"] {
        for origin in Self.origins {
          for redirection in Self.redirections {
            let selection = Selection(
              policy: policy, scheme: scheme, origin: origin, redirection: redirection)
            guard let expectation = selection.expectation(in: expansions) else { continue }
            let referrer = await selection.sentReferrer()
            let passed = referrer == selection.expected(expectation)
            outcomes.append(
              ("\(policy ?? "unset"): \(scheme) to \(origin), \(redirection)", passed))
          }
        }
      }
    }
    try Ratchet(upstreamPath: Self.upstreamPath).check(outcomes)
  }

  /// Every expansion of every specification entry, with the entry's policy, in file order.
  /// The file has `//` comment lines, which go before parsing.
  static func expansions() throws -> [[String: Any]] {
    let text = String(
      decoding: try Fixtures.wptData("referrer-policy/spec.src.json"), as: UTF8.self)
    let json = text.split(separator: "\n", omittingEmptySubsequences: false)
      .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
      .joined(separator: "\n")
    let root = try #require(
      try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
    let specification = try #require(root["specification"] as? [[String: Any]])
    return specification.flatMap { $0["test_expansion"] as? [[String: Any]] ?? [] }
  }
}

/// One combination of the dimensions run here.
struct Selection {
  var policy: String?
  var scheme: String
  var origin: String
  var redirection: String

  /// The expectation of the last matching override, else of the last matching default.
  func expectation(in expansions: [[String: Any]]) -> String? {
    let matching = expansions.filter(matches)
    let override = matching.last { $0["expansion"] as? String == "override" }
    return (override ?? matching.last)?["expectation"] as? String
  }

  private func matches(_ expansion: [String: Any]) -> Bool {
    let deliveryValue = expansion["delivery_value"]
    let policyMatches =
      policy == nil ? deliveryValue is NSNull : (deliveryValue as? String) == policy
    return policyMatches
      && Self.includes(expansion["delivery_type"], "http-rp")
      && Self.includes(expansion["source_scheme"], scheme)
      && Self.includes(expansion["origin"], origin)
      && Self.includes(expansion["redirection"], redirection)
  }

  /// `"*"`, the value, or a list holding it.
  private static func includes(_ field: Any?, _ value: String) -> Bool {
    if let single = field as? String { return single == "*" || single == value }
    return (field as? [String])?.contains(value) ?? false
  }

  var pageURL: WebURL {
    WebURL(
      "\(scheme)://web-platform.test:\(Self.port(scheme))/referrer-policy/gen/page.html?q=1#f")!
  }

  static func port(_ scheme: String) -> Int { scheme == "https" ? 8443 : 8000 }

  static func origin(_ kind: String) -> String {
    let scheme = kind.hasSuffix("https") ? "https" : "http"
    let host = kind.hasPrefix("cross") ? "www1.web-platform.test" : "web-platform.test"
    return "\(scheme)://\(host):\(port(scheme))"
  }

  /// The `Referer` value the expectation means.
  func expected(_ expectation: String) -> String? {
    switch expectation {
    case "origin": pageURL.origin.serialized + "/"
    case "stripped-referrer": pageURL.serialized(excludingFragment: true)
    default: nil
    }
  }

  /// Fetches the target in "no-cors" mode (so the CORS seam stays out of it) with the page as
  /// referrer and the policy as the page's, and reads the `Referer` the last request sent.
  func sentReferrer() async -> String? {
    let target = Self.origin(origin) + "/fetch/api/resources/method.py"
    let start: String
    switch redirection {
    case "keep-origin":
      start = Self.origin(origin) + "/fetch/api/resources/redirect.py?simple&location=" + target
    case "swap-origin":
      let swapped =
        origin.hasPrefix("same") ? "cross" + origin.dropFirst(4) : "same" + origin.dropFirst(5)
      let swappedTarget = Self.origin(String(swapped)) + "/fetch/api/resources/method.py"
      start =
        Self.origin(origin) + "/fetch/api/resources/redirect.py?simple&location=" + swappedTarget
    default:
      start = target
    }
    let network = FixtureNetwork()
    var request = Request(url: WebURL(start)!)
    request.mode = .noCORS
    request.origin = .origin(pageURL.origin)
    request.referrer = .url(pageURL)
    request.policyContainerReferrerPolicy = policy.flatMap(ReferrerPolicy.init(rawValue:)) ?? .none
    _ = await Fetcher(network: network).fetch(request)
    return network.requests.last?.headerList.get("Referer")
  }
}
