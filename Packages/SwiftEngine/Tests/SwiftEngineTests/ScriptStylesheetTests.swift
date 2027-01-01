import DOM
import DisplayList
import Foundation
import ScriptEngineInterface
import Testing
import Typesetting

@testable import SwiftEngine

/// What a page's scripts read of its linked stylesheets with `getComputedStyle()`.
@MainActor
@Suite struct ScriptStylesheetTests {
  private func page(stylesheetTimeLimit: Duration = .seconds(20)) -> SwiftPage {
    let page = SwiftPage(
      fetcher: DocumentFetcher(transport: FixtureTransport()),
      textMeasurer: FixedWidthTextMeasurer(), stylesheetTimeLimit: stylesheetTimeLimit)
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    return page
  }

  private func load(_ name: String, in page: SwiftPage) async throws {
    page.load(URL(string: FixtureTransport.url(name).serialized)!)
    try await wait { page.rendered != nil }
  }

  /// The attribute of the page's `html` element.
  private func attribute(_ name: String, in page: SwiftPage) -> String? {
    guard let loaded = page.live?.loaded else { return nil }
    let dom = loaded.tree.dom
    return dom.descendants(of: loaded.document).lazy
      .compactMap { dom.attribute(name, of: $0) }.first
  }

  @Test func aScriptSeesTheStylesheetsBeforeIt() async throws {
    let page = page()
    try await load("scripts-read-stylesheets.html", in: page)

    #expect(attribute("data-head", in: page) == "linked|imported|")
    #expect(attribute("data-body", in: page) == "later")
  }

  @Test func aStylesheetThatNeverComesHoldsScriptsOnlyUntilTheLimit() async throws {
    let page = page(stylesheetTimeLimit: .seconds(1))
    try await load("scripts-wait-for-a-hanging-stylesheet.html", in: page)

    #expect(attribute("data-head", in: page) == "later")
  }

  @Test func aScriptReadsAStylesheetThatLandedLater() async throws {
    let page = page()
    try await load("live.html", in: page)
    func run(_ script: String) {
      page.live?.run {
        try? page.live?.realm.runClassicScript(ScriptSource(text: script, url: "test.js"))
      }
    }
    run(
      """
      const link = document.createElement("link");
      link.rel = "stylesheet";
      link.href = "read-later.css";
      document.head.append(link);
      """)
    try await wait {
      run(
        """
        document.documentElement.setAttribute(
          "data-read", getComputedStyle(document.documentElement).getPropertyValue("--later"))
        """)
      return attribute("data-read", in: page) == "later"
    }
  }
}
