import ArticleExtraction
import Testing

/// Metadata from `meta` elements.
@Suite struct MetaElementsTests {
  @Test func readsOpenGraph() throws {
    let article = try #require(try FixturePage("Metadata/open-graph").article)
    #expect(article.byline == "Jane Doe")
    #expect(article.excerpt == "A flood in the lower town.")
    #expect(article.publishedTime == "2025-03-04")
    #expect(article.siteName == "The Daily Example")
    #expect(article.title == "The river rose")
  }

  @Test func readsDublinCoreFirst() throws {
    let article = try #require(try FixturePage("Metadata/dublin-core").article)
    #expect(article.byline == "Jane Doe, John Roe")
    #expect(article.excerpt == "A flood in the lower town.")
    #expect(article.title == "The river rose")
  }

  @Test func decodesTextThePageEscapedTwice() throws {
    let article = try #require(try FixturePage("Metadata/escaped-twice").article)
    #expect(article.title == "Rivers & towns <b> 🌊")
    #expect(article.byline == nil)
  }

  @Test func areNilWhenThePageSaysNothing() throws {
    let article = try #require(try FixturePage("Metadata/nothing").article)
    #expect(article == Article(content: article.content, excerpt: article.excerpt))
  }
}
