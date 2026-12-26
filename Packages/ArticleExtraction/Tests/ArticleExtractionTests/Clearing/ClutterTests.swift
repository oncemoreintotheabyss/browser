import ArticleExtraction
import Testing

/// Each page says itself what is to go and what is to stay: its texts start with `Remove:`
/// and `Keep:`.
@Suite struct ClutterTests {
  @Test(arguments: [
    ("chapters-of-the-page", 6), ("sidebar-in-a-table", 3), ("stories-beside-the-article", 0),
  ])
  func leavesOutWhatStandsBesideTheArticle(page: String, kept: Int) throws {
    let content = try #require(try FixturePage("Clearing/\(page)").article?.content)
    #expect(content.contains("The river rose in the night"))
    #expect(!content.contains("Remove:"))
    #expect(content.ranges(of: "Keep:").count == kept)
  }

  @Test func leavesOutThePlayersControlsAndNotTheVideo() throws {
    let content = try #require(try FixturePage("Clearing/player-controls").article?.content)
    #expect(!content.contains("Remove:"))
    #expect(content.contains("river.mp4"))
    #expect(content.ranges(of: "Keep:").count == 5)
  }

  @Test(arguments: [
    ("biography-of-the-author", 1),
    ("chapter-named-comments", 1),
    ("comments", 0),
    ("controls", 1),
    ("form-around-the-page", 0),
    ("links-to-other-stories", 3),
    ("list-of-links-that-is-the-article", 6),
    ("named-boxes", 3),
    ("table-of-contents", 2),
  ])
  func leavesTheArticle(page: String, kept: Int) throws {
    let content = try #require(try FixturePage("Clearing/\(page)").article?.content)
    #expect(!content.contains("Remove:"))
    #expect(content.ranges(of: "Keep:").count == kept)
    #expect(content.contains("The river rose in the night") || page.hasPrefix("list-of-links"))
  }

  @Test func leavesOutLabelsAndNotSentencesWithTheSameWord() throws {
    let content = try #require(try FixturePage("Clearing/labels").article?.content)
    #expect(!content.contains("Advertisement"))
    #expect(content.contains("Advertising was not"))
  }

  @Test func leavesOutWhatDoesNotShow() throws {
    let content = try #require(
      try FixturePage("Clearing/scripts-and-empty-elements").article?.content)
    #expect(!content.localizedCaseInsensitiveContains("remove"))
    #expect(!content.contains("<p></p>"))
    #expect(!content.contains("<div>"))
    #expect(content.contains("<p>Keep <em>this</em> space.</p>"))
    #expect(content.contains("<a id=\"note\"></a>"))
    #expect(content.contains("<hr>"))
  }
}
