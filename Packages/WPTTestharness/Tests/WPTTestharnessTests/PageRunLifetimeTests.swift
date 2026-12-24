import DOM
import DocumentParser
import Foundation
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

/// A page run frees its realm when it is over, and with it the realm's JavaScript heap: a run
/// that kept it would cost a run of many pages memory for each (#2878).
@MainActor
@Suite struct PageRunLifetimeTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private static let root = package.appending(path: "Tests/Fixtures/wpt")

  private func page(_ name: String) -> TestharnessPage {
    TestharnessPage(
      path: name, root: Self.root, resources: Self.package.appending(path: "Suites/wpt/resources"))
  }

  @Test func aRunFreesItsRealm() throws {
    let engine = RealmWatchingEngine()

    _ = try page("asynchronous.html").run(
      engine: engine, selectors: NoSelectors(), computedStyle: NoComputedStyle())

    #expect(engine.liveRealms == 0)
  }

  @Test func aRunThatFetchesFreesItsRealm() async throws {
    let engine = RealmWatchingEngine()

    _ = try await page("asynchronous.html").run(
      engine: engine, selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), fetcher: FixtureFileFetcher(root: Self.root))

    #expect(engine.liveRealms == 0)
  }
}
