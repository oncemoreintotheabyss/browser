import ArticleExtraction
import Foundation
import WebURL

/// A page in `Tests/Fixtures/`, as if it came from `https://example.com/news/river.html`.
struct FixturePage {
  let html: String

  /// The page at `path`, such as `Metadata/open-graph`.
  init(_ path: String) throws {
    let file = URL(filePath: #filePath)
      .deletingLastPathComponent()
      .appending(path: "../Fixtures/\(path).html")
    html = try String(contentsOf: file, encoding: .utf8)
  }

  var article: Article? {
    WebURL("https://example.com/news/river.html").flatMap {
      Article(extractedFrom: html, url: $0)
    }
  }
}
