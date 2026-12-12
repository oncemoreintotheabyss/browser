import Foundation
import Testing
import WebURL

@testable import WebSecurity

/// The nested header-policy cases ported from web-platform-tests `permissions-policy/` to
/// `Tests/Fixtures/permissions-policy/nested-header-policy.json`, under the ratchet: a frame in
/// a frame, each document with its own header, and whether the innermost documents'
/// `document.permissionsPolicy.allowedFeatures()` include `fullscreen`.
@Suite struct PermissionsPolicyNestedFixtureTests {
  struct Fixture: Decodable {
    var groups: [Group]
  }

  struct Group: Decodable {
    var file: String
    var header: String
    var cases: [Case]
  }

  struct Case: Decodable {
    var name: String
    var frame: String
    var frameHeader: String
    var expected: [Bool]
  }

  static let origins = [
    "cross": "https://www.web-platform.test:8443",
    "cross1": "https://www1.web-platform.test:8443",
    "same": "https://web-platform.test:8443",
  ]

  @Test func nestedHeaderPolicies() throws {
    let data = try Data(contentsOf: Suite.fixture("permissions-policy/nested-header-policy.json"))
    let fixture = try JSONDecoder().decode(Fixture.self, from: data)
    var outcomes: [Outcome] = []
    for group in fixture.groups {
      for testCase in group.cases {
        let results = try Self.innermostResults(testCase, header: group.header)
        let name = Suite.escaped("\(group.file): \(testCase.name)")
        outcomes.append(Outcome(name: name, passed: results == testCase.expected))
      }
    }
    #expect(outcomes.count == 18)
    try Ratchet(
      name: nil, suite: "wpt-ported", path: "permissions-policy/nested-header-policy"
    ).check(outcomes)
    try PortedFiles.report(outcomes)
  }

  /// Local `*`, `self`, `()`, then remote `*`, `self`, `()`.
  static func innermostResults(_ testCase: Case, header: String) throws -> [Bool] {
    let top = try origin("same")
    let middle = try origin(testCase.frame)
    let topDocument = PermissionsPolicyDocument(
      policy: PermissionsPolicy(container: nil, origin: top, header: header), origin: top)
    let middleDocument = document(
      at: middle, header: "fullscreen=\(testCase.frameHeader)", in: topDocument)
    var results: [Bool] = []
    for innerOrigin in [middle, try origin("cross1")] {
      for innerHeader in ["*", "self", "()"] {
        let inner = document(
          at: innerOrigin, header: "fullscreen=\(innerHeader)", in: middleDocument)
        results.append(
          PermissionsPolicyIntrospection(document: inner).allowedFeatures().contains("fullscreen"))
      }
    }
    return results
  }

  /// A document at `origin` in a frame of `parent` with no `allow` attribute.
  static func document(
    at origin: WebURL.Origin, header: String, in parent: PermissionsPolicyDocument
  ) -> PermissionsPolicyDocument {
    let container = PermissionsPolicy.Container(
      documentPolicy: parent.policy, documentOrigin: parent.origin)
    let policy = PermissionsPolicy(container: container, origin: origin, header: header)
    return PermissionsPolicyDocument(policy: policy, origin: origin)
  }

  static func origin(_ name: String) throws -> WebURL.Origin {
    try #require(origins[name].flatMap { WebURL($0) }).origin
  }
}
