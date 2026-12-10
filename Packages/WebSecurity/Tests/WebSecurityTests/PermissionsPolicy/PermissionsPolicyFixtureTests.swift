import Foundation
import Testing
import WebURL

@testable import WebSecurity

/// The header-policy cases ported from web-platform-tests `permissions-policy/` to
/// `Tests/Fixtures/permissions-policy/header-policy.json`, under the ratchet.
@Suite struct PermissionsPolicyFixtureTests {
  struct Fixture: Decodable {
    var groups: [Group]
  }

  struct Group: Decodable {
    var file: String
    var header: String
    var cases: [Case]
  }

  struct Case: Decodable {
    var frame: String
    var allow: String?
    var enabled: Bool
  }

  static let top = WebURL("https://web-platform.test:8443/permissions-policy/test.html")!.origin
  static let frames = [
    "same": "https://web-platform.test:8443",
    "cross": "https://www.web-platform.test:8443",
    "cross1": "https://www1.web-platform.test:8443",
  ]

  @Test func headerPolicies() throws {
    let data = try Data(contentsOf: Suite.fixture("permissions-policy/header-policy.json"))
    let fixture = try JSONDecoder().decode(Fixture.self, from: data)
    var outcomes: [Outcome] = []
    for group in fixture.groups {
      for testCase in group.cases {
        let enabled = try Self.isEnabled(testCase, header: group.header)
        let name = "\(group.file): \(testCase.frame) frame, allow \(testCase.allow ?? "none")"
        outcomes.append(Outcome(name: name, passed: enabled == testCase.enabled))
      }
    }
    #expect(outcomes.count > 40)
    try Ratchet(name: nil, suite: "wpt-ported", path: "permissions-policy/header-policy").check(
      outcomes)
    try PortedFiles.report(outcomes)
  }

  static func isEnabled(_ testCase: Case, header: String) throws -> Bool {
    let frame = try #require(frames[testCase.frame].flatMap { WebURL($0) }).origin
    let topPolicy = PermissionsPolicy(container: nil, origin: top, header: header)
    let containerPolicy = PermissionsPolicyDirective.containerPolicy(
      allow: testCase.allow,
      allowFullscreen: false,
      documentOrigin: top,
      declaredOrigin: frame,
      registry: .standard
    )
    let container = PermissionsPolicy.Container(
      documentPolicy: topPolicy,
      documentOrigin: top,
      containerPolicy: containerPolicy
    )
    let framePolicy = PermissionsPolicy(container: container, origin: frame, header: nil)
    let document = PermissionsPolicyDocument(policy: framePolicy, origin: frame)
    return document.isFeatureEnabled("fullscreen", for: frame, report: false).isEnabled
  }
}
