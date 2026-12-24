import Foundation
import Testing

@Suite struct GeneratedPageMarkupTests {
  private func markup(_ path: String) throws -> GeneratedPageMarkup {
    GeneratedPageMarkup(markup: try String(contentsOf: Suite.url("wpt/\(path)"), encoding: .utf8))
  }

  @Test func readsTheMetaPolicy() throws {
    let page = try markup("mixed-content/gen/top.meta/opt-in/fetch.https.html")

    #expect(page.metaPolicy == "block-all-mixed-content")
  }

  @Test func readsNoMetaPolicyWhenThereIsNone() throws {
    let page = try markup("mixed-content/gen/top.meta/unset/fetch.https.html")

    #expect(page.metaPolicy == nil)
  }

  @Test func collectsOnlyTheInlineScripts() throws {
    let page = try markup("mixed-content/gen/top.meta/opt-in/fetch.https.html")

    #expect(page.inlineScripts.count == 1)
    #expect(page.inlineScripts.first?.contains("TestCase(") == true)
  }
}
