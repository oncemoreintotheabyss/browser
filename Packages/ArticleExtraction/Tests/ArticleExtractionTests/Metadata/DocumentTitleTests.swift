import ArticleExtraction
import Testing

/// Titles that only the `title` element gives.
@Suite struct DocumentTitleTests {
  @Test(arguments: [
    ("title-with-hyphen", "The river rose - why it did"),
    ("title-with-short-start", "News | The river rose in the night"),
    ("title-with-site-name-after-bar", "The river rose | Weather"),
    ("title-with-site-name-after-dash", "The river rose"),
  ])
  func leavesOutTheSiteName(page: String, title: String) throws {
    let article = try #require(try FixturePage("Metadata/\(page)").article)
    #expect(article.title == title)
  }
}
