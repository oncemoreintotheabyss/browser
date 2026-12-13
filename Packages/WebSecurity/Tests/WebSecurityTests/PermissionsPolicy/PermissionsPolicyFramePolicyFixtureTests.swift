import Foundation
import Testing
import WebURL

@testable import WebSecurity

/// The frame-policy cases ported from web-platform-tests `permissions-policy/` to
/// `Tests/Fixtures/permissions-policy/frame-policy.json`, under the ratchet: whether an
/// `<iframe>`'s `permissionsPolicy.allowedFeatures()` includes `fullscreen`.
@Suite struct PermissionsPolicyFramePolicyFixtureTests {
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
    var src: String?
    var srcdoc: Bool
    var allow: String?
    var allowfullscreen: Bool
    var sandbox: Bool
    var allowed: Bool
  }

  static let top = WebURL("https://web-platform.test:8443/permissions-policy/test.html")!
  static let path = "/permissions-policy/resources/permissions-policy-allowedfeatures.html"
  static let sources = [
    "cross": "https://www.web-platform.test:8443" + path,
    "cross1": "https://www1.web-platform.test:8443" + path,
    "data": "data:text/html,<h1>data: URL</h1>",
    "same": "https://web-platform.test:8443" + path,
  ]

  @Test func framePolicies() throws {
    let data = try Data(contentsOf: Suite.fixture("permissions-policy/frame-policy.json"))
    let fixture = try JSONDecoder().decode(Fixture.self, from: data)
    var outcomes: [Outcome] = []
    for group in fixture.groups {
      for testCase in group.cases {
        let allowed = try Self.allowedFeatures(testCase, header: group.header)
          .contains("fullscreen")
        let name = "\(group.file): \(testCase.name)"
        outcomes.append(Outcome(name: name, passed: allowed == testCase.allowed))
      }
    }
    #expect(outcomes.count > 300)
    try Ratchet(name: nil, suite: "wpt-ported", path: "permissions-policy/frame-policy").check(
      outcomes)
    try PortedFiles.report(outcomes)
  }

  static func allowedFeatures(_ testCase: Case, header: String) throws -> [String] {
    let topOrigin = top.origin
    let src = try testCase.src.map { try #require(sources[$0].flatMap { WebURL($0) }) }
    let declaredOrigin = PermissionsPolicyDeclaredOrigin.of(
      documentOrigin: topOrigin,
      sandbox: testCase.sandbox ? "allow-scripts" : nil,
      hasSrcdoc: testCase.srcdoc,
      src: src
    )
    let containerPolicy = PermissionsPolicyDirective.containerPolicy(
      allow: testCase.allow,
      allowFullscreen: testCase.allowfullscreen,
      documentOrigin: topOrigin,
      declaredOrigin: declaredOrigin,
      registry: .standard
    )
    let container = PermissionsPolicy.Container(
      documentPolicy: PermissionsPolicy(container: nil, origin: topOrigin, header: header),
      documentOrigin: topOrigin,
      containerPolicy: containerPolicy
    )
    let frame = PermissionsPolicyIntrospection(container: container, declaredOrigin: declaredOrigin)
    return frame.allowedFeatures()
  }
}
