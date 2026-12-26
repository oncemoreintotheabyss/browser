import ArticleExtraction
import Testing

/// Metadata from JSON-LD.
@Suite struct StructuredArticleTests {
  @Test func winsOverMetaElements() throws {
    let article = try #require(try FixturePage("Metadata/json-ld").article)
    #expect(article.byline == "Jane Doe, John Roe")
    #expect(article.excerpt == "A flood in the lower town.")
    #expect(article.publishedTime == "2025-03-04T05:06:07Z")
    #expect(article.siteName == "The Daily Example")
    #expect(article.title == "The river rose")
  }

  @Test func isReadInsideCDATAMarkers() throws {
    let article = try #require(try FixturePage("Metadata/json-ld-in-cdata").article)
    #expect(article.title == "The river rose again")
  }

  @Test func givesTheNameWhenTheTitleHasItAndNotTheHeadline() throws {
    let article = try #require(try FixturePage("Metadata/json-ld-name-in-title").article)
    #expect(article.title == "Lower Town")
  }

  @Test func givesTheHeadlineWhenTheNameIsTheSites() throws {
    let article = try #require(try FixturePage("Metadata/json-ld-name-of-site").article)
    #expect(article.title == "The river rose")
  }

  @Test func isIgnoredWhenItIsNoArticle() throws {
    let article = try #require(try FixturePage("Metadata/json-ld-of-something-else").article)
    #expect(article.title == "The river rose, again")
  }

  @Test func givesNoBylineForAnAuthorThatIsOnlyText() throws {
    let article = try #require(try FixturePage("Metadata/json-ld-author-as-text").article)
    #expect(article.title == "The river rose")
    #expect(article.byline == nil)
  }
}
