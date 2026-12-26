import EngineInterface
import Foundation
import Testing

@testable import WebKitEngine

/// The HTML a WebKit page gives of itself.
@MainActor
struct WebKitMarkupTests {
  let page = WebKitPage()

  @Test
  func `a page with nothing loaded has no markup`() async {
    #expect(await page.markup() == nil)
  }

  @Test
  func `the markup is what the page's script left, not what was sent`() async throws {
    page.load(Fixture.changedByScript.url)
    try await wait { page.title == Fixture.changedByScript.title && !page.isLoading }

    let markup = try #require(await page.markup())

    #expect(markup.hasPrefix("<html lang=\"en\">"))
    #expect(markup.contains("<p id=\"note\">As the script left it.</p>"))
    #expect(!markup.contains("As it was sent."))
  }

  @Test(arguments: ["icon-32.png", "notes.txt", "data.json"])
  func `a file that is not a page has no markup`(name: String) async throws {
    page.load(Fixture.file(named: name))
    try await wait { page.currentURL != nil && !page.isLoading }

    #expect(await page.markup() == nil)
  }
}
