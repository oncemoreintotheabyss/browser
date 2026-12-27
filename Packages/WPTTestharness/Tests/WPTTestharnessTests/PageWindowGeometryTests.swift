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

/// An 800 by 600 viewport: enough to show that the page's window geometry reaches its realm.
@MainActor
private final class FixedWindowGeometry: WindowGeometryReading {
  func geometry(of document: NodeID) -> WindowGeometry {
    WindowGeometry(
      viewport: ViewportGeometry(width: 800, height: 600, scrollX: 0, scrollY: 0),
      frame: WindowFrame(left: 0, top: 0, width: 800, height: 600),
      screen: ScreenGeometry(
        width: 800, height: 600, availableWidth: 800, availableHeight: 600, colorDepth: 24),
      devicePixelRatio: 1)
  }
}

/// JavaScriptCore, keeping the document host of each realm it makes.
@MainActor
private final class HostWatchingEngine: PageScriptEngine {
  private let engine = JavaScriptCoreEngine()
  private(set) var hosts: [DocumentHost] = []

  func makeWindowRealm(console: @escaping ConsoleSink, document: DocumentHost?) -> any ScriptRealm {
    if let document { hosts.append(document) }
    return engine.makeWindowRealm(console: console, document: document)
  }
}

/// The window geometry a page is given reaches the host its realm is made with, so its
/// scripts see the viewport the caller styles it at.
@MainActor
@Suite struct PageWindowGeometryTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private let page = TestharnessPage(
    path: "asynchronous.html", root: Self.package.appending(path: "Tests/Fixtures/wpt"),
    resources: Self.package.appending(path: "Suites/wpt/resources"))

  @Test func aRunGivesItsHostTheWindowGeometry() throws {
    let engine = HostWatchingEngine()
    let windowGeometry = FixedWindowGeometry()

    _ = try page.run(
      engine: engine, selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      windowGeometry: windowGeometry)

    #expect(engine.hosts.first?.windowGeometry === windowGeometry)
  }

  @Test func aRunWithAFetcherGivesItsHostTheWindowGeometry() async throws {
    let engine = HostWatchingEngine()
    let windowGeometry = FixedWindowGeometry()

    _ = try await page.run(
      engine: engine, selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      windowGeometry: windowGeometry, fetcher: FixtureFileFetcher(root: Self.package))

    #expect(engine.hosts.first?.windowGeometry === windowGeometry)
  }
}
