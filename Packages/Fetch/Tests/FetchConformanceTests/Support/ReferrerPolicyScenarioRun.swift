import Testing
import WPTPageFetching
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// One scenario of a generated referrer-policy file, at the request level: the subresource's
/// request from the top-level page, with the page's policy as its policy container's and the
/// element's `referrerpolicy` or `rel=noreferrer` on the request, fetched from wptserve (its
/// `redirect.py` for the redirections), and the `Referer` the last request carried checked
/// against what upstream's `checkResult` accepts: the expected referrer or a stricter one, down
/// to none. The subresource kind changes nothing at this level: every kind gets its referrer
/// the same way.
struct ReferrerPolicyScenarioRun {
  var file: ReferrerPolicyGeneratedFile
  var scenario: ReferrerPolicyGeneratedFile.Scenario

  /// The page's URL: the file's own, or for a length test `/` padded with `A`s to the length.
  let pageURL: WebURL

  private let server: WPTServer
  /// Shared by the scenarios of every file, so that they share its connections.
  private let network: any HTTPNetwork

  init(
    file: ReferrerPolicyGeneratedFile, scenario: ReferrerPolicyGeneratedFile.Scenario,
    server: WPTServer, network: any HTTPNetwork
  ) throws {
    self.file = file
    self.scenario = scenario
    self.server = server
    self.network = network
    let root = try server.url(scenario.sourceScheme, path: "/")
    let padding = file.lengthTest.map {
      String(repeating: "A", count: max(0, $0.length - root.serialized.count))
    }
    pageURL = try server.url(scenario.sourceScheme, path: "/" + (padding ?? file.path))
  }

  /// The URL of `path` on a scenario's `origin`, such as `cross-https`.
  private func url(on origin: String, path: String) throws -> WebURL {
    try server.url(
      origin.hasSuffix("https") ? "https" : "http",
      subdomain: origin.hasPrefix("cross") ? "www1" : nil, path: path)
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

  func passes() async throws -> Bool {
    let referrer = try await sentReferrer()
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

  /// The URLs requested: the target, after `redirect.py` on the scenario's origin pointing at
  /// it on that origin ("keep-origin") or the other one ("swap-origin").
  private func requestedURLs() throws -> [WebURL] {
    let origin = scenario.origin
    var targetOrigin = origin
    if scenario.redirection == "swap-origin" {
      targetOrigin =
        origin.hasPrefix("same") ? "cross" + origin.dropFirst(4) : "same" + origin.dropFirst(5)
    }
    let target = try url(on: targetOrigin, path: "/fetch/api/resources/method.py")
    guard ["keep-origin", "swap-origin"].contains(scenario.redirection) else { return [target] }
    let redirect = "/fetch/api/resources/redirect.py?simple&location=" + target.serialized
    return [try url(on: origin, path: redirect), target]
  }

  private func sentReferrer() async throws -> String? {
    let urls = try requestedURLs()
    let network = RecordingNetwork(network)
    var request = Request(url: urls[0])
    request.mode = .noCORS
    request.origin = .origin(pageURL.origin)
    request.referrer = scenario.isRelNoReferrer ? .noReferrer : .url(pageURL)
    request.referrerPolicy =
      scenario.attributePolicy.flatMap { ReferrerPolicy(rawValue: $0.lowercased()) } ?? .none
    request.policyContainerReferrerPolicy = pagePolicy
    let response = await Fetcher(network: network).fetch(request)
    // The server answered every redirection, so the last request is the target's.
    try #require(
      network.requests.map(\.currentURL) == urls, "\(String(describing: response.networkError))")
    return network.requests.last?.headerList.get("Referer")
  }
}
