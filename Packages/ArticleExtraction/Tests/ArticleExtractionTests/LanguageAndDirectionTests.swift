import ArticleExtraction
import Testing

@Suite struct LanguageAndDirectionTests {
  @Test func comeFromTheNearestElementThatStatesThem() throws {
    let article = try #require(try FixturePage("Metadata/language-and-direction").article)
    #expect(article.language == "ar-EG")
    #expect(article.direction == .rightToLeft)
  }
}
