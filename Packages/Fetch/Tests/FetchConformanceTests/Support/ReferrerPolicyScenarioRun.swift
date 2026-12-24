import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// One scenario of a generated referrer-policy file, at the request level: the subresource's
/// request from the top-level page, with the page's policy as its policy container's and the
/// element's `referrerpolicy` or `rel=noreferrer` on the request, fetched through
/// `FixtureNetwork` (its `redirect.py` for the redirections), and the `Referer` the last request
/// carried checked against what upstream's `checkResult` accepts: the expected referrer or a
/// stricter one, down to none. The subresource kind changes nothing at this level: every kind
/// gets its referrer the same way.
struct ReferrerPolicyScenarioRun {
  var file: ReferrerPolicyGeneratedFile
  var scenario: ReferrerPolicyGeneratedFile.Scenario

  static func port(_ scheme: String) -> Int { scheme == "https" ? 8443 : 8000 }

  /// `http://web-platform.test:8000` and the like, for a scenario's `origin`.
  static func origin(_ kind: String) -> String {
    let scheme = kind.hasSuffix("https") ? "https" : "http"
    let host = kind.hasPrefix("cross") ? "www1.web-platform.test" : "web-platform.test"
    return "\(scheme)://\(host):\(port(scheme))"
  }

  /// The page's URL: the file's own, or for a length test `/` padded with `A`s to the length.
  var pageURL: WebURL {
    let origin = "\(scenario.sourceScheme)://web-platform.test:\(Self.port(scenario.sourceScheme))"
    guard let length = file.lengthTest?.length else { return WebURL("\(origin)/\(file.path)")! }
    let padding = String(repeating: "A", count: max(0, length - origin.count - 1))
    return WebURL("\(origin)/\(padding)")!
  }

  /// The policy the page's `<meta name="referrer">` or `Referrer-Policy` header gives it, with
  /// HTML's legacy `<meta>` values mapped.
  var pagePolicy: ReferrerPolicy {
    guard let value = file.pagePolicy?.lowercased() else { return .none }
    let legacy = [
      "always": "unsafe-url", "default": "strict-origin-when-cross-origin",
      "never": "no-referrer", "origin-when-crossorigin": "origin-when-cross-origin",
    ]
    return ReferrerPolicy(rawValue: legacy[value] ?? value) ?? .none
  }

  /// Whether the scenario is one this runs: from the top-level document.
  var isRun: Bool { !scenario.hasSourceContexts }

  func passes() async -> Bool {
    let referrer = await sentReferrer()
    let expectation = file.lengthTest?.expectation ?? scenario.expectation
    return accepted(expectation).contains(referrer)
  }

  /// `referrerUrlResolver`: the referrers the expectation allows, stricter ones included.
  func accepted(_ expectation: String) -> [String?] {
    let origin: String? = pageURL.origin.serialized + "/"
    switch expectation {
    case "origin": return [origin, nil]
    case "stripped-referrer": return [pageURL.serialized(excludingFragment: true), origin, nil]
    default: return [nil]
    }
  }

  /// The URL first requested: the target, or `redirect.py` on the scenario's origin pointing
  /// at the target on that origin ("keep-origin") or the other one ("swap-origin").
  var startURL: WebURL {
    let path = "/fetch/api/resources/method.py"
    let target = Self.origin(scenario.origin) + path
    switch scenario.redirection {
    case "keep-origin":
      return WebURL(Self.redirect(on: scenario.origin, to: target))!
    case "swap-origin":
      let origin = scenario.origin
      let swapped =
        origin.hasPrefix("same") ? "cross" + origin.dropFirst(4) : "same" + origin.dropFirst(5)
      return WebURL(Self.redirect(on: origin, to: Self.origin(String(swapped)) + path))!
    default:
      return WebURL(target)!
    }
  }

  static func redirect(on origin: String, to target: String) -> String {
    Self.origin(origin) + "/fetch/api/resources/redirect.py?simple&location=" + target
  }

  func sentReferrer() async -> String? {
    let network = FixtureNetwork()
    var request = Request(url: startURL)
    request.mode = .noCORS
    request.origin = .origin(pageURL.origin)
    request.referrer = scenario.isRelNoReferrer ? .noReferrer : .url(pageURL)
    request.referrerPolicy =
      scenario.attributePolicy.flatMap { ReferrerPolicy(rawValue: $0.lowercased()) } ?? .none
    request.policyContainerReferrerPolicy = pagePolicy
    _ = await Fetcher(network: network).fetch(request)
    return network.requests.last?.headerList.get("Referer")
  }
}
