import ArticleExtraction
import Testing

@Suite struct ArticleFindingTests {
  @Test(arguments: ["article-element", "main-role", "no-landmark", "small-article-beside-the-text"])
  func findsThePartWithTheText(page: String) throws {
    let article = try #require(try FixturePage("Finding/\(page)").article)
    #expect(article.content.contains("The river rose in the night"))
    #expect(article.content.contains("counted what was lost"))
    #expect(!article.content.contains("Example News"))
    #expect(!article.content.contains("Weather"))
    #expect(!article.content.contains("boots"))
    #expect(!article.content.contains("teaser"))
  }

  @Test func keepsTheElementsOfASplitArticleTogether() throws {
    let content = try #require(try FixturePage("Finding/split-with-same-class").article?.content)
    #expect(content.ranges(of: "The river rose in the night").count == 3)
    #expect(content.ranges(of: "<p>").count == 8)
    #expect(!content.contains("Boots"))
  }

  @Test func keepsAParagraphThatStandsBeforeTheRest() throws {
    let content = try #require(
      try FixturePage("Finding/paragraph-before-the-rest").article?.content)
    #expect(content.hasPrefix("<h2>In short</h2><p id=\"first\">"))
    #expect(content.contains("counted what was lost"))
  }

  @Test func findsAPoemByItsShortLines() throws {
    let content = try #require(try FixturePage("Finding/poem").article?.content)
    #expect(content.ranges(of: "nobody heard it").count == 16)
    #expect(!content.contains("All the poems"))
  }

  @Test func countsIdeographsAsMoreThanLetters() throws {
    let article = try #require(try FixturePage("Finding/japanese").article)
    #expect(article.content.contains("町長"))
    #expect(!article.content.contains("天気"))
    #expect(article.language == "ja")
  }

  @Test(arguments: ["list-of-other-sites", "short-sections", "article-before-other-stories"])
  func keepsAnArticleWithLinkedHeadings(page: String) throws {
    let content = try #require(try FixturePage("Finding/\(page)").article?.content)
    #expect(content.contains("two engineers looked") || content.contains("Two engineers looked"))
  }

  @Test(arguments: [
    "empty", "home-page", "home-page-of-articles", "login-form", "search-results", "section-front",
  ])
  func findsNothingWhereThereIsNoArticle(page: String) throws {
    #expect(try FixturePage("Finding/\(page)").article == nil)
  }
}
