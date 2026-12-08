import Foundation
import Testing
import WebURL

@testable import WebSecurity

/// web-platform-tests' `mixed-content/spec.src.json` and `upgrade-insecure-requests/spec.src.json`,
/// the data their generated `gen/` tests come from, evaluated for a top-level `https` document:
/// every delivery value, subresource, origin, and redirection the file lists that is not
/// excluded, through `SecurityFeaturesFetch`. The source contexts other than "top" (iframes,
/// workers) change nothing here and are not run.
@Suite struct SecurityFeaturesConformanceTests {
  static let redirections = ["no-redirect", "keep-scheme", "swap-scheme", "downgrade"]

  @Test func mixedContent() throws {
    let path = "mixed-content/spec.src.json"
    let outcomes = try Self.outcomes(path, deliveryValues: [nil, "opt-in"]) { _ in
      SecurityFeaturesFetch()
    }
    #expect(outcomes.count > 100)
    // The data's cases count as a whole; the generated files that test them in every context
    // are reported as not run yet (`WPTNotRunYetTests`), so the row is not complete before.
    try Ratchet(name: "wpt mixed-content", suite: "wpt", path: path, runsWholeFile: true)
      .check(outcomes)
  }

  @Test func upgradeInsecureRequests() throws {
    let path = "upgrade-insecure-requests/spec.src.json"
    let outcomes = try Self.outcomes(path, deliveryValues: [nil, "upgrade"]) { deliveryValue in
      var fetch = SecurityFeaturesFetch()
      if deliveryValue == "upgrade" {
        fetch.insecureRequests = InsecureRequestsPolicy(
          upgradesRequests: true,
          upgradeInsecureNavigations: [
            InsecureRequestsPolicy.HostAndPort(SecurityFeaturesFetch.document)
          ]
        )
      }
      return fetch
    }
    #expect(outcomes.count > 20)
    try Ratchet(
      name: "wpt upgrade-insecure-requests", suite: "wpt", path: path, runsWholeFile: true
    ).check(outcomes)
  }

  /// One outcome per selection with an expectation. A delivery value is tried with each
  /// delivery type until one is not excluded, as the two deliver the same policy.
  static func outcomes(
    _ path: String,
    deliveryValues: [String?],
    fetcher: (String?) -> SecurityFeaturesFetch
  ) throws -> [Outcome] {
    let spec = try SecurityFeaturesSpec(Suite.url("wpt/\(path)"))
    var outcomes: [Outcome] = []
    for deliveryValue in deliveryValues {
      let fetch = fetcher(deliveryValue)
      for subresourceName in try SecurityFeaturesSpec.schemaValues(of: "subresource").sorted() {
        guard let subresource = Subresource(subresourceName) else { continue }

        for origin in SecurityFeaturesFetch.origins.keys.sorted() {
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

            let outcome = fetch.fetch(subresource, origin: origin, redirection: redirection)
            let name =
              "\(deliveryValue ?? "unset"): \(subresourceName) to \(origin), \(redirection)"
            outcomes.append(Outcome(name: name, passed: Self.meets(outcome, expectation)))
          }
        }
      }
    }
    return outcomes
  }

  static func meets(_ outcome: SecurityFeaturesFetch.Outcome?, _ expectation: String) -> Bool {
    switch (expectation, outcome) {
    case ("blocked", .blocked): true
    case ("allowed", .loaded): true
    case ("upgraded", .loaded(upgraded: true)): true
    default: false
    }
  }
}
