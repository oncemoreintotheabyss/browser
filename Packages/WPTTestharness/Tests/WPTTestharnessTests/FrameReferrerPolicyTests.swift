import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing
import WPTTestharness

/// Selectors that never parse: the fixture pages do not use them.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

/// A frame's document gets its policy container's referrer policy from its response's
/// `Referrer-Policy` and its `<meta name="referrer">` elements, a srcdoc document its
/// parent's, and the requests its window makes name it as their client (#2412).
@MainActor
@Suite struct FrameReferrerPolicyTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private func clients() async throws -> [String: ResourceClient?] {
    let root = Self.package.appending(path: "Tests/Fixtures/wpt")
    let fetcher = FixtureFileFetcher(root: root)
    let page = TestharnessPage(
      path: "frame-referrer-policies.any.js", root: root,
      resources: Self.package.appending(path: "Suites/wpt/resources"))
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      fetcher: fetcher)
    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
    return Dictionary(
      fetcher.requests.map { (URL(string: $0.url)?.lastPathComponent ?? "", $0.client) },
      uniquingKeysWith: { first, _ in first })
  }

  @Test func aFramesResponseGivesItTheLastPolicyItsHeaderNames() async throws {
    let clients = try await clients()

    #expect(clients["from-header-frame"]??.referrerPolicy == "origin")
  }

  @Test func aMetaElementReplacesThePolicyAsTheParserReachesIt() async throws {
    let clients = try await clients()

    #expect(clients["from-meta-frame"]??.referrerPolicy == "origin")
    #expect(clients["from-later-meta-frame"]??.referrerPolicy == "no-referrer")
    #expect(clients["plain.js"]??.referrerPolicy == "no-referrer")
  }

  @Test func aSrcdocDocumentInheritsItsParentsPolicy() async throws {
    let clients = try await clients()

    #expect(clients["from-srcdoc-frame"]??.referrerPolicy == "no-referrer")
    #expect(clients["from-srcdoc-frame"]??.url == "about:srcdoc")
  }

  @Test func aSrcdocDocumentInheritsThePagesHeaderPolicy() async throws {
    let root = Self.package.appending(path: "Tests/Fixtures/wpt")
    let fetcher = FixtureFileFetcher(root: root)
    let page = TestharnessPage(
      path: "srcdoc-referrer-policy.any.js", root: root,
      resources: Self.package.appending(path: "Suites/wpt/resources"))
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      referrerPolicy: "same-origin",
      fetcher: fetcher)

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
    let request = fetcher.requests.first { $0.url.hasSuffix("/from-page-srcdoc-frame") }
    #expect(request?.client?.referrerPolicy == "same-origin")
    #expect(request?.client?.url == "about:srcdoc")
  }

  @Test func aFramesDocumentHasTheReferrerItsNavigationWentOutWith() async throws {
    let root = Self.package.appending(path: "Tests/Fixtures/wpt")
    let page = TestharnessPage(
      path: "frame-referrer.any.js", root: root,
      resources: Self.package.appending(path: "Suites/wpt/resources"))
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), encodings: PageEncodings(), fetcher: FixtureFileFetcher(root: root))

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
  }

  @Test func anIframesNavigationNamesItsDocumentAsTheClient() async throws {
    let clients = try await clients()

    let pageURL = clients["policy-meta-frame.html"]??.url
    #expect(pageURL?.contains("/frame-referrer-policies.any.") == true, "\(pageURL ?? "none")")
  }
}
