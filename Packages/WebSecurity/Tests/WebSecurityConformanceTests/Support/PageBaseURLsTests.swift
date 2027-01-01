import DocumentParser
import Foundation
import Testing

@testable import WPTPagePolicies

@MainActor
@Suite struct PageBaseURLsTests {
  /// The base URL of the fixture's document, whose own URL is `about:blank`.
  private func baseURL(ofFixture name: String) throws -> String {
    let html = try String(
      contentsOf: Suite.fixture("content-security-policy/\(name)"), encoding: .utf8)
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    return PageBaseURLs(policies: PagePolicies(servedHeaders: []))
      .baseURL(of: document, in: tree.dom)
  }

  @Test func aBaseElementThePolicyAllowsCounts() throws {
    #expect(try baseURL(ofFixture: "base-uri-allowed.html") == "http://elsewhere.test/folder/")
  }

  @Test func aBaseElementThePolicyBlocksDoesNotCount() throws {
    #expect(try baseURL(ofFixture: "base-uri-none.html") == "about:blank")
  }
}
