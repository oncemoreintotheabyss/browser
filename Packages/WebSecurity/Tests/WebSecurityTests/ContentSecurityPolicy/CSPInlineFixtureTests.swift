import Foundation
import Testing
import WebURL

@testable import WebSecurity

/// The inline cases ported from web-platform-tests `content-security-policy/` to
/// `Tests/Fixtures/content-security-policy/inline.json`, under the ratchet.
@Suite struct CSPInlineFixtureTests {
  struct Fixture: Decodable {
    var cases: [Case]
  }

  struct Case: Decodable {
    var file: String
    var policy: String
    var type: String
    var source: String
    var element: Element?
    var blocked: Bool
  }

  struct Element: Decodable {
    var script: Bool
    var attributes: [[String]]?
    var nonce: String?
    var parserInserted: Bool
  }

  static let document = WebURL("http://web-platform.test:8000/content-security-policy/test.html")!

  @Test func inlineChecks() throws {
    let data = try Data(contentsOf: Suite.fixture("content-security-policy/inline.json"))
    let fixture = try JSONDecoder().decode(Fixture.self, from: data)
    let outcomes = try fixture.cases.map { testCase in
      let blocked = try Self.isBlocked(testCase)
      return Outcome(name: Suite.escaped(testCase.file), passed: blocked == testCase.blocked)
    }
    #expect(outcomes.count == fixture.cases.count)
    try Ratchet(name: nil, suite: "wpt-ported", path: "content-security-policy/inline").check(
      outcomes)
    try PortedFiles.report(outcomes)
  }

  static func isBlocked(_ testCase: Case) throws -> Bool {
    let policy = try #require(ContentSecurityPolicy(parsingMetaContent: testCase.policy))
    let list = CSPList(policies: [policy], selfOrigin: document.origin)
    let type = try #require(CSPInlineType(rawValue: testCase.type))
    guard type != .navigation else {
      let url = try #require(WebURL(testCase.source))
      let request = CSPRequest(url: url, destination: .document)
      return list.shouldBlockNavigation(request, isFormSubmission: false).isBlocked
    }

    // An attribute's element is the `<img>` that carries it.
    let element = testCase.element ?? Element(script: false, parserInserted: true)
    let attributes = (element.attributes ?? []).map {
      CSPInlineElement.Attribute(name: $0[0], value: $0[1])
    }
    let inlineElement = CSPInlineElement(
      isScript: element.script,
      attributes: attributes,
      nonce: element.nonce ?? "",
      isParserInserted: element.parserInserted
    )
    return list.shouldBlockInline(inlineElement, type: type, source: testCase.source).isBlocked
  }
}
