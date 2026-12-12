import Foundation
import Testing
import WebURL

@testable import WebSecurity

/// The request cases ported from web-platform-tests `content-security-policy/` to
/// `Tests/Fixtures/content-security-policy/requests.json`, under the ratchet.
@Suite struct CSPRequestFixtureTests {
  struct Fixture: Decodable {
    var groups: [Group]
  }

  struct Group: Decodable {
    var file: String
    var document: String
    var url: String?
    var destination: String
    var deliveries: [String]
    var policy: String?
    var cases: [Case]
  }

  struct Case: Decodable {
    var name: String
    var policy: String?
    var document: String?
    var url: String?
    var nonce: String?
    var integrity: String?
    var parser: String?
    var blocked: Bool
  }

  @Test func requests() throws {
    let data = try Data(contentsOf: Suite.fixture("content-security-policy/requests.json"))
    let fixture = try JSONDecoder().decode(Fixture.self, from: data)
    var outcomes: [Outcome] = []
    for group in fixture.groups {
      for testCase in group.cases {
        for delivery in group.deliveries {
          let policy = testCase.policy ?? group.policy ?? ""
          if delivery == "header", policy.contains("\n") || policy.contains("\r") { continue }
          let blocked = try Self.isBlocked(testCase, in: group, policy: policy, delivery: delivery)
          let name = "\(Self.caseName(testCase.name, in: group.file)) (\(delivery))"
          outcomes.append(Outcome(name: Suite.escaped(name), passed: blocked == testCase.blocked))
        }
      }
    }
    #expect(outcomes.count > 100)
    try Ratchet(name: nil, suite: "wpt-ported", path: "content-security-policy/requests").check(
      outcomes)
    try PortedFiles.report(outcomes)
  }

  /// `file: name`, the upstream file first. A group that names a directory (`img-src/`) has
  /// cases named after their file in it (`img-src-4_1.sub.html: same origin`), so the case's
  /// file is the directory and that file; a case that is its file's only one is named
  /// `the request`.
  static func caseName(_ name: String, in file: String) -> String {
    guard file.hasSuffix("/") else { return "\(file): \(name)" }

    let parts = name.components(separatedBy: ": ")
    let rest = parts.dropFirst().joined(separator: ": ")
    return "\(file)\(parts[0]): \(rest.isEmpty ? "the request" : rest)"
  }

  static func isBlocked(_ testCase: Case, in group: Group, policy: String, delivery: String) throws
    -> Bool
  {
    let document = try #require(WebURL(testCase.document ?? group.document))
    let url = try #require(WebURL(testCase.url ?? group.url ?? ""))
    let list = cspList(policy, delivery: delivery, document: document)
    let request = CSPRequest(
      url: url,
      destination: try #require(RequestDestination(rawValue: group.destination)),
      nonce: testCase.nonce ?? "",
      integrityMetadata: testCase.integrity ?? "",
      parserMetadata: ParserMetadata(rawValue: testCase.parser ?? "") ?? .none
    )
    return list.shouldBlock(request).isBlocked
  }

  static func cspList(_ policy: String, delivery: String, document: WebURL) -> CSPList {
    guard delivery == "meta" else {
      return CSPList(
        contentSecurityPolicy: [policy],
        contentSecurityPolicyReportOnly: [],
        responseURL: document
      )
    }
    let policies = ContentSecurityPolicy(parsingMetaContent: policy).map { [$0] } ?? []
    return CSPList(policies: policies, selfOrigin: document.origin)
  }
}
