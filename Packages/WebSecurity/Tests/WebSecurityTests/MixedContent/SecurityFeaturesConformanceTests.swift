import Foundation
import Testing
import WebURL

@testable import WebSecurity

/// web-platform-tests' generated `mixed-content/gen/` and `upgrade-insecure-requests/gen/` files,
/// read as data (`GeneratedTestFile`) and run through `SecurityFeaturesFetch` from the context
/// each scenario names (`SecurityFeaturesContext`): the `https` page with the file's
/// `Content-Security-Policy`, or a frame, srcdoc document, or worker inside it. Each file is
/// reported under its own path.
@Suite struct SecurityFeaturesConformanceTests {
  static let directories = ["mixed-content", "upgrade-insecure-requests"]

  static let paths: [String] = directories.flatMap { directory in
    (try? GeneratedTestFile.allPaths(in: directory)) ?? []
  }

  @Test func findsTheGeneratedFiles() {
    #expect(Self.paths.count == 573)
  }

  @Test(arguments: paths)
  func runsAGeneratedFile(path: String) throws {
    let file = try GeneratedTestFile(path: path)
    let page = SecurityFeaturesContext(pagePolicy: file.policy)
    let outcomes = file.scenarios.map { scenario in
      let context = scenario.sourceContexts.reduce(Optional(page)) { context, source in
        context?.nested(source)
      }
      let outcome = Subresource(scenario.subresource).flatMap { subresource in
        context?.fetch.fetch(
          subresource, origin: scenario.origin, redirection: scenario.redirection)
      }
      return Outcome(
        name: scenario.description, passed: Self.meets(outcome, scenario.expectation))
    }
    #expect(outcomes.isEmpty == false)
    let directory = path.split(separator: "/").first.map(String.init) ?? path
    try Ratchet(name: "wpt \(directory)", suite: "wpt", path: path).check(outcomes)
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
