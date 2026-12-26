import Foundation
import ReaderMode
import Testing

/// A page in `Tests/Fixtures/`, as if it came from `https://example.com/news/river.html`.
struct FixturePage {
  let html: String

  init(_ name: String) throws {
    let file = URL(filePath: #filePath)
      .deletingLastPathComponent()
      .appending(path: "../Fixtures/\(name).html")
    html = try String(contentsOf: file, encoding: .utf8)
  }

  func readerPage(font: ReaderFont = .serif, locale: String = "en_US") async throws -> String? {
    await ReaderPage.html(
      forArticleIn: html, from: try #require(URL(string: "https://example.com/news/river.html")),
      font: font, locale: Locale(identifier: locale), timeZone: .gmt)
  }
}
