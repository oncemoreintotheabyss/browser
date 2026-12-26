import ArticleExtraction
import Testing

@Suite struct PlayerTests {
  @Test func keepsPlayersAndNoOtherEmbeds() throws {
    let content = try #require(try FixturePage("Media/players").article?.content)
    #expect(!content.contains("remove"))
    #expect(content.contains(#"<iframe src="https://www.youtube.com/embed/one""#))
    #expect(content.contains(#"<iframe src="https://player.vimeo.com/video/2">"#))
    #expect(content.contains("http://www.dailymotion.com/swf/three"))
  }

  @Test func keepsVideoAndAudio() throws {
    let content = try #require(try FixturePage("Media/players").article?.content)
    #expect(
      content.contains(
        #"<video src="https://example.com/four.mp4" poster="https://example.com/four.jpg" controls="">"#
      ))
    #expect(content.contains(#"<track src="https://example.com/four.vtt" kind="captions">"#))
    #expect(
      content.contains(#"<audio controls=""><source src="https://example.com/five.mp3"></audio>"#))
  }
}
