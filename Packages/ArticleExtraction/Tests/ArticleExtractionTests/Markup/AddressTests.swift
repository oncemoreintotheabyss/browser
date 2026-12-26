import ArticleExtraction
import Testing

@Suite struct AddressTests {
  @Test(arguments: [
    ##"<a href="https://example.com/media/flood.html#levels">Relative</a>"##,
    #"<a href="https://other.example/a">other host</a>"#,
    #"<a href="mailto:news@example.com">mail</a>"#,
    #"<a href="http://[broken">broken</a>"#,
    ##"<a href="https://example.com/media/#not-this-page">against the base</a>"##,
    #"src="https://example.com/media/bridge.jpg""#,
    "https://example.com/media/bridge.jpg, https://example.com/media/bridge-large.jpg 2x",
    #"<video src="https://example.com/media/boats.mp4" poster="https://example.com/boats.jpg">"#,
    #"<source src="https://example.com/media/boats.webm">"#,
    #"<track src="https://example.com/media/boats.vtt">"#,
    #"<audio src="https://example.com/media/rain.mp3">"#,
    #"<blockquote cite="https://example.com/media/mayor.html">"#,
  ])
  func addressesAreAbsolute(part: String) throws {
    let content = try #require(try FixturePage("Markup/addresses").article?.content)
    #expect(content.contains(part))
  }

  @Test func aLinkToAPlaceInThePageStaysOne() throws {
    let content = try #require(try FixturePage("Markup/addresses").article?.content)
    #expect(content.contains(##"<a href="#نهر">Note</a>"##))
    #expect(content.contains(#"<div id="نهر">"#))
  }

  @Test func aLinkThatRunsAScriptBecomesItsContent() throws {
    let content = try #require(try FixturePage("Markup/addresses").article?.content)
    #expect(content.contains("script <em>link</em>."))
    #expect(!content.contains("javascript"))
  }
}
