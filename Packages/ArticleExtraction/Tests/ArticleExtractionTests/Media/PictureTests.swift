import ArticleExtraction
import Testing

@Suite struct PictureTests {
  @Test func takesTheRealAddressOfAPictureThatWaitsForAScript() throws {
    let content = try #require(try FixturePage("Media/pictures-that-wait").article?.content)
    #expect(content.contains(#"<img alt="named" src="https://example.com/named.jpg?size=large">"#))
    #expect(content.contains(#"<img alt="unnamed" src="https://example.com/unnamed.webp">"#))
    #expect(content.contains(#"<img alt="blurred" src="https://example.com/sharp.jpg">"#))
    #expect(content.contains(#"<img alt="shown" src="https://example.com/shown.jpg">"#))
    #expect(
      content.contains(
        #"alt="set" src="https://example.com/set-large.jpg" srcset="https://example.com/set-small.jpg 320w, https://example.com/set-large.jpg 1280w""#
      ))
    #expect(
      content.contains(
        #"<picture><source type="image/webp" srcset="https://example.com/picture.webp 2x"><img alt="picture""#
      ))
  }

  @Test func putsThePictureOfANoscriptInThePlaceOfItsStandIn() throws {
    let content = try #require(try FixturePage("Media/noscript-pictures").article?.content)
    #expect(
      content.contains(
        #"<figure><img alt="waits" src="https://example.com/waits.jpg"><figcaption>The lower town.</figcaption>"#
      ))
    #expect(
      content.contains(
        #"<figure><img alt="copy" src="https://example.com/large/copy.jpg"></figure>"#))
    #expect(
      content.contains(
        #"<img alt="another" src="https://example.com/another.jpg"><img alt="extra""#))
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
