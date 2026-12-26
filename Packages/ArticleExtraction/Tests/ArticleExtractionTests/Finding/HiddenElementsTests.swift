import ArticleExtraction
import Testing

@Suite struct HiddenElementsTests {
  @Test func areLeftOut() throws {
    let content = try #require(try FixturePage("Finding/hidden-parts").article?.content)
    #expect(!content.contains("Hidden by"))
    #expect(!content.contains("Hidden from"))
    #expect(content.contains("Hidden until found."))
    #expect(content.contains("Shown by display."))
  }

  /// Some pages hide the body until their script has run.
  @Test func areInTheBodyAndNotTheBodyItself() throws {
    let content = try #require(try FixturePage("Finding/hidden-body").article?.content)
    #expect(content.contains("The river rose"))
  }
}
