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

/// A page's `test_driver`, from upstream's `testdriver.js`, is answered by the driver the
/// page's caller gives.
@MainActor
@Suite struct TestDriverTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private static let page = TestharnessPage(
    path: "test-driver-cookies.https.any.js",
    root: package.appending(path: "Tests/Fixtures/wpt"),
    resources: package.appending(path: "Suites/wpt/resources"),
    origin: TestharnessPage.secureOrigin)

  @Test func thePagesTestDriverIsAnsweredByTheDriverItsCallerGives() async throws {
    let driver = KeptTestDriverCookies()
    let results = try await Self.page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      testDriver: driver, fetcher: PathEchoFetcher())

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass, .pass, .pass], "\(results)")
    #expect(Set(driver.urls) == [Self.page.url])
  }

  @Test func withoutADriverTheCommandsRejectAsUpstreamsDo() async throws {
    let results = try await Self.page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      fetcher: PathEchoFetcher())

    #expect(results.harnessStatus == .completed)
    #expect(results.subtests.first?.message?.contains("not implemented") == true, "\(results)")
  }
}
