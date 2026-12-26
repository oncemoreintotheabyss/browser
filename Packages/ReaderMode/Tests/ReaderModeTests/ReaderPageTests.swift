import ReaderMode
import Testing

@Suite struct ReaderPageTests {
  @Test func aPageWithoutAnArticleGivesNothing() async throws {
    #expect(try await FixturePage("no-article").readerPage() == nil)
  }

  @Test func theTitleComesFirstThenAuthorSiteAndDate() async throws {
    let page = try #require(try await FixturePage("full").readerPage())
    let details =
      "<p class=\"details\"><bdi>Jane &lt;script&gt; Doe</bdi> · <bdi>Example News</bdi> · "
      + "<bdi>March 4, 2026</bdi></p>"
    #expect(page.contains("<h1>Water &amp; &lt;b&gt;stone&lt;/b&gt;</h1>" + details))
    #expect(page.contains("<title>Water &amp; &lt;b&gt;stone&lt;/b&gt;</title>"))
  }

  @Test func theDateIsWrittenForTheReader() async throws {
    let page = try #require(try await FixturePage("full").readerPage(locale: "de_DE"))
    #expect(page.contains("<bdi>4. März 2026</bdi>"))
  }

  @Test func whatTheArticleDoesNotSayIsLeftOut() async throws {
    let page = try #require(try await FixturePage("bare").readerPage())
    #expect(!page.contains("<h1>"))
    #expect(!page.contains("class=\"details\""))
    #expect(page.contains("<html>"))
  }

  @Test func theLanguageAndDirectionAreTheArticles() async throws {
    let page = try #require(try await FixturePage("full").readerPage())
    #expect(page.contains("<html lang=\"en\" dir=\"ltr\">"))
  }

  @Test(arguments: [
    (ReaderFont.serif, "ui-serif, Georgia, serif"), (.sansSerif, "system-ui, sans-serif"),
  ])
  func theFontIsTheOneAskedFor(font: ReaderFont, family: String) async throws {
    let page = try #require(try await FixturePage("full").readerPage(font: font))
    #expect(page.contains("font: 20px/1.6 \(family);"))
  }

  @Test func nothingButPicturesAndSoundLoadsAndNothingRuns() async throws {
    let page = try #require(try await FixturePage("full").readerPage())
    let policy =
      "default-src 'none'; img-src * data:; media-src *; style-src 'unsafe-inline'; "
      + "form-action 'none'; base-uri 'none'"
    let start = try #require(
      page.range(of: "<meta http-equiv=\"Content-Security-Policy\" content=\"\(policy)\">"))
    let style = try #require(page.range(of: "<style>"))
    #expect(start.upperBound < style.lowerBound)
    #expect(!page.contains("<script"))
  }

  @Test func aPlayerBecomesALinkToItsVideo() async throws {
    let page = try #require(try await FixturePage("full").readerPage())
    let links = [
      ("https://www.youtube.com/watch?v=abc123", "The river, filmed from the bridge"),
      ("https://vimeo.com/76543", "Video on vimeo.com"),
      ("https://www.dailymotion.com/embed/video/x9y8", "Video on dailymotion.com"),
      ("https://www.youtube.com/watch?v=old456", "Video on youtube.com"),
    ]
    for (address, text) in links {
      #expect(page.contains("<a class=\"player\" href=\"\(address)\">\(text)</a>"))
    }
    #expect(page.ranges(of: "class=\"player\"").count == links.count)
    #expect(!page.contains("<iframe") && !page.contains("<object") && !page.contains("<embed"))
  }

  @Test func picturesAndPlainVideoStay() async throws {
    let page = try #require(try await FixturePage("full").readerPage())
    #expect(page.contains("src=\"https://example.com/news/river.jpg\""))
    #expect(page.contains("<figcaption>The lower town on Tuesday.</figcaption>"))
    #expect(page.contains("<video src=\"https://example.com/news/flood.mp4\""))
  }

  @Test func aTableIsInABoxThatScrolls() async throws {
    let page = try #require(try await FixturePage("full").readerPage())
    #expect(page.contains("<div class=\"table\"><table>"))
  }
}
