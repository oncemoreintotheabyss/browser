import ArticleExtraction
import Testing

@Suite struct TitleAndBylineTests {
  @Test func takesTheTitleOutOfTheText() throws {
    let content = try #require(try FixturePage("Clearing/repeated-title").article?.content)
    #expect(!content.contains("<h1>"))
    #expect(!content.contains("Remove:"))
    #expect(content.contains("river.jpg"))
    #expect(content.contains("<h2>The river rose again</h2>"))
  }

  @Test func keepsAFirstHeadingThatIsNotTheTitle() throws {
    let content = try #require(try FixturePage("Clearing/other-first-heading").article?.content)
    #expect(content.contains("<h1>A night on the roof</h1>"))
  }

  @Test(arguments: [
    ("byline", "Jane Doe, John Roe", "By "),
    ("byline-by-name", "By Jane Doe", "By Jane"),
    ("byline-in-metadata-too", "Jane Doe", "By Jane"),
  ])
  func takesTheBylineOutOfTheText(page: String, byline: String, line: String) throws {
    let article = try #require(try FixturePage("Clearing/\(page)").article)
    #expect(article.byline == byline)
    #expect(!article.content.contains(line))
    #expect(article.content.contains("Keep:") || page == "byline-by-name")
  }

  @Test func takesNoBylineFromABiography() throws {
    let article = try #require(try FixturePage("Clearing/biography-of-the-author").article)
    #expect(article.byline == nil)
  }

  @Test func keepsTheOpeningThatStandsUnderTheTitle() throws {
    let content = try #require(
      try FixturePage("Clearing/opening-under-the-title").article?.content)
    #expect(content.hasPrefix("<p>A flood in the lower town"))
    #expect(!content.contains("Elsewhere"))
    #expect(!content.contains("Published on"))
  }
}
