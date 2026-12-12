import Foundation
import Testing
import WebURL

@testable import WebSecurity

/// web-platform-tests' generated `mixed-content/gen/` and `upgrade-insecure-requests/gen/` files
/// whose scenarios run in the top-level document (`top.meta/`, `top.http-rp/`), read as data
/// (`GeneratedTestFile`) and run through `SecurityFeaturesFetch` from an `https` page with the
/// file's `Content-Security-Policy`. Each file is reported under its own path. The files for
/// frames, srcdoc documents, and workers need their scenarios run in those contexts, and are
/// reported as not run yet (`WPTNotRunYetTests`).
@Suite struct SecurityFeaturesConformanceTests {
  static let directories = ["mixed-content", "upgrade-insecure-requests"]

  static let paths: [String] = directories.flatMap { directory in
    (try? GeneratedTestFile.topLevelPaths(in: directory)) ?? []
  }

  @Test func findsTheGeneratedFiles() {
    #expect(Self.paths.count == 152)
  }

  @Test(arguments: paths)
  func runsAGeneratedFile(path: String) throws {
    let file = try GeneratedTestFile(path: path)
    let fetch = Self.fetch(policy: file.policy)
    let outcomes = file.scenarios.map { scenario in
      let outcome = Subresource(scenario.subresource).flatMap { subresource in
        fetch.fetch(subresource, origin: scenario.origin, redirection: scenario.redirection)
      }
      return Outcome(
        name: scenario.description, passed: Self.meets(outcome, scenario.expectation))
    }
    #expect(outcomes.isEmpty == false)
    let directory = path.split(separator: "/").first.map(String.init) ?? path
    try Ratchet(name: "wpt \(directory)", suite: "wpt", path: path, runsWholeFile: true)
      .check(outcomes)
  }

  /// The page's own policy, as main fetch sees it: `upgrade-insecure-requests` upgrades;
  /// `block-all-mixed-content` is obsolete and changes nothing.
  static func fetch(policy: String?) -> SecurityFeaturesFetch {
    var fetch = SecurityFeaturesFetch()
    let document = SecurityFeaturesFetch.document
    let list = CSPList(
      contentSecurityPolicy: policy.map { [$0] } ?? [],
      contentSecurityPolicyReportOnly: [],
      responseURL: document
    )
    fetch.insecureRequests = InsecureRequestsPolicy(cspList: list, url: document)
    return fetch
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
