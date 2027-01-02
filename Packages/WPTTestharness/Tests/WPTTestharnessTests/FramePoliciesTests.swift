import ConformanceRunner
import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing
import WPTTestharness

/// Selectors that never parse: the fixture page does not use them.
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

/// A frame's document has the policies its response delivered, or those of the document it was
/// made in when it has no response of its own (#3904).
@MainActor
@Suite struct FramePoliciesTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private func outcomes(
    of path: String = "frame-policies.html", fetcher: (TestharnessPage) -> any ResourceFetching
  ) async throws -> [CaseResult] {
    let page = TestharnessPage(
      path: path, root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"))
    return try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      policies: MarkerPolicies(markers: ["first"]), fetcher: fetcher(page)
    ).caseResults
  }

  @Test func eachFramesDocumentHasPoliciesOfItsOwn() async throws {
    let results = try await outcomes { FixtureFileFetcher(root: $0.root) }

    #expect(results.map(\.outcome) == Array(repeating: .pass, count: 6), "\(results)")
  }

  /// A response the policies it delivers do not let be framed loads an error document (#3905).
  @Test func aResponseThatMayNotBeFramedLoadsAnErrorDocument() async throws {
    let results = try await outcomes(of: "frame-framing.html") {
      FixtureFileFetcher(root: $0.root)
    }

    #expect(results.map(\.outcome) == Array(repeating: .pass, count: 3), "\(results)")
  }

  @Test func theCheckoutsHeadersDeliverAFramesPolicies() async throws {
    let results = try await outcomes { CheckoutFetcher(page: $0) }
    let named = Dictionary(uniqueKeysWithValues: results.map { ($0.id, $0.outcome) })

    #expect(
      named[
        "a frame's document has the policies its response delivers, and hears of their violations"
      ] == .pass, "\(results)")
  }
}
