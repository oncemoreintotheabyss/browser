import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// The HTML a Swift page gives of itself.
@MainActor
@Suite struct SwiftPageMarkupTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  private func load(_ name: String) async throws {
    page.load(try #require(URL(string: FixtureTransport.url(name).serialized)))
    try await wait { !page.isLoading && page.currentURL != nil }
  }

  @Test func aPageWithNothingLoadedHasNoMarkup() async {
    #expect(await page.markup() == nil)
  }

  @Test func theMarkupIsWhatThePagesScriptLeft() async throws {
    try await load("changed-by-script.html")

    let markup = try #require(await page.markup())

    #expect(markup.contains("<html lang=\"en\">"))
    withKnownIssue("Page scripts are not given the document yet (#1389)") {
      #expect(markup.contains("<p id=\"note\">As the script left it.</p>"))
      #expect(!markup.contains("As it was sent."))
    }
  }

  @Test func theMarkupInsideNoscriptIsNotEscaped() async throws {
    try await load("noscript.html")

    let markup = try #require(await page.markup())

    #expect(markup.contains("<noscript id=\"notice\"><div>"))
  }

  @Test(arguments: ["colors-4x2.png", "plain.txt"])
  func aFileThatIsNotAPageHasNoMarkup(name: String) async throws {
    try await load(name)

    #expect(await page.markup() == nil)
  }
}
