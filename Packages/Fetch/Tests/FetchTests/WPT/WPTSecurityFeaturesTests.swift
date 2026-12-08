import Testing
import WebSecurity
import WebURL

@testable import Fetch

/// web-platform-tests' `mixed-content/spec.src.json` and `upgrade-insecure-requests/spec.src.json`,
/// the data their generated `gen/` tests come from, run through `Fetcher` from a top-level
/// `https` page: every delivery value, subresource, origin, and redirection the file lists that
/// is not excluded. `WebSecurity` runs the same files through its own model of main fetch and
/// reports them; these are not reported again, so the report does not count them twice.
@Suite struct WPTSecurityFeaturesTests {
  static let page = WebURL("https://web-platform.test:8443/mixed-content/test.html")!
  static let redirections = ["no-redirect", "keep-scheme", "swap-scheme", "downgrade"]

  static let origins: [String: String] = [
    "cross-http": "http://not-web-platform.test:8000",
    "cross-http-downgrade": "http://not-web-platform.test:8443",
    "cross-https": "https://not-web-platform.test:8443",
    "cross-ws": "ws://not-web-platform.test:8666",
    "cross-ws-downgrade": "ws://not-web-platform.test:8667",
    "cross-wss": "wss://not-web-platform.test:8667",
    "same-http": "http://web-platform.test:8000",
    "same-http-downgrade": "http://web-platform.test:8443",
    "same-https": "https://web-platform.test:8443",
    "same-ws": "ws://web-platform.test:8666",
    "same-ws-downgrade": "ws://web-platform.test:8667",
    "same-wss": "wss://web-platform.test:8667",
  ]

  @Test func mixedContent() async throws {
    let path = "mixed-content/spec.src.json"
    let outcomes = try await Self.outcomes(path, deliveryValues: [nil, "opt-in"])
    #expect(outcomes.count > 100)
    try Ratchet(upstreamPath: "wpt/\(path)", isReported: false).check(outcomes)
  }

  @Test func upgradeInsecureRequests() async throws {
    let path = "upgrade-insecure-requests/spec.src.json"
    let outcomes = try await Self.outcomes(path, deliveryValues: [nil, "upgrade"])
    #expect(outcomes.count > 20)
    try Ratchet(upstreamPath: "wpt/\(path)", isReported: false).check(outcomes)
  }

  /// One outcome per selection with an expectation. A delivery value is tried with each
  /// delivery type until one is not excluded, as the two deliver the same policy.
  static func outcomes(_ path: String, deliveryValues: [String?]) async throws
    -> [(name: String, passed: Bool)]
  {
    let spec = try SecurityFeaturesSpec(path)
    var outcomes: [(name: String, passed: Bool)] = []
    for deliveryValue in deliveryValues {
      for subresourceName in try SecurityFeaturesSpec.schemaValues(of: "subresource").sorted() {
        guard let subresource = SecurityFeaturesSubresource(subresourceName) else { continue }

        for origin in origins.keys.sorted() {
          for redirection in redirections {
            let selections = ["meta", "http-rp"].map { deliveryType in
              SecurityFeaturesSpec.Selection(
                deliveryType: deliveryType,
                deliveryValue: deliveryValue,
                redirection: redirection,
                subresource: subresourceName,
                origin: origin
              )
            }
            guard let expectation = selections.lazy.compactMap(spec.expectation).first else {
              continue
            }

            let loaded = await fetch(
              subresource, origin: origin, redirection: redirection,
              upgrades: deliveryValue == "upgrade")
            let name =
              "\(deliveryValue ?? "unset"): \(subresourceName) to \(origin), \(redirection)"
            outcomes.append((name, meets(loaded, expectation)))
          }
        }
      }
    }
    return outcomes
  }

  /// Whether the subresource loaded, and over `https` from an insecure URL if so; nil when it
  /// was blocked or failed.
  static func fetch(
    _ subresource: SecurityFeaturesSubresource,
    origin: String,
    redirection: String,
    upgrades: Bool
  ) async -> Bool? {
    guard let base = origins[origin],
      let url = WebURL(base + "/common/security-features/subresource/x?redirection=\(redirection)")
    else { return nil }

    let network = SecurityFeaturesNetwork()
    let request = subresource.request(to: url, from: page, client: client(upgrades: upgrades))
    let response = await Fetcher(network: network).fetch(request)
    guard !response.isNetworkError, let final = network.requests.last?.currentURL else {
      return nil
    }
    let wasInsecure = url.scheme == "http" || url.scheme == "ws"
    return wasInsecure && final.scheme == "https"
  }

  static func client(upgrades: Bool) -> RequestClient {
    let navigations = upgrades ? [InsecureRequestsPolicy.HostAndPort(page)] : []
    return RequestClient(
      cspList: CSPList(selfOrigin: page.origin),
      insecureRequestsPolicy: InsecureRequestsPolicy(
        upgradesRequests: upgrades, upgradeInsecureNavigations: Set(navigations)),
      mixedContent: MixedContent(clientOrigin: page.origin)
    )
  }

  static func meets(_ upgraded: Bool?, _ expectation: String) -> Bool {
    switch (expectation, upgraded) {
    case ("blocked", nil): true
    case ("allowed", .some): true
    case ("upgraded", true): true
    default: false
    }
  }
}
