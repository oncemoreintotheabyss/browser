import ArticleExtraction
import Testing

@Suite struct PictureTests {
  @Test func takesTheRealAddressOfAPictureThatWaitsForAScript() throws {
    let content = try #require(try FixturePage("Media/pictures-that-wait").article?.content)
    #expect(content.contains(#"<img alt="named" src="/named.jpg?size=large">"#))
    #expect(content.contains(#"<img alt="unnamed" src="/unnamed.webp">"#))
    #expect(content.contains(#"<img alt="blurred" src="/sharp.jpg">"#))
    #expect(content.contains(#"<img alt="shown" src="/shown.jpg">"#))
    #expect(
      content.contains(
        #"alt="set" src="/set-large.jpg" srcset="/set-small.jpg 320w, /set-large.jpg 1280w""#))
    #expect(
      content.contains(
        #"<picture><source type="image/webp" srcset="/picture.webp 2x"><img alt="picture""#))
  }

  @Test func putsThePictureOfANoscriptInThePlaceOfItsStandIn() throws {
    let content = try #require(try FixturePage("Media/noscript-pictures").article?.content)
    #expect(
      content.contains(
        #"<figure><img alt="waits" src="/waits.jpg"><figcaption>The lower town.</figcaption>"#))
    #expect(content.contains(#"<figure><img alt="copy" src="/large/copy.jpg"></figure>"#))
    #expect(content.contains(#"<img alt="another" src="/another.jpg"><img alt="extra""#))
    #expect(!content.contains("noscript"))
    #expect(!content.contains("Remove:"))
  }

  @Test func leavesOutPicturesThatShowNothing() throws {
    let content = try #require(
      try FixturePage("Media/pictures-that-show-nothing").article?.content)
    #expect(!content.localizedCaseInsensitiveContains("remove"))
    #expect(content.ranges(of: "Keep:").count == 3)
  }
}
