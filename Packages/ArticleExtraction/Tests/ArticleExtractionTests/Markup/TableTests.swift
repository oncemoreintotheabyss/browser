import ArticleExtraction
import Testing

@Suite struct TableTests {
  @Test(arguments: ["<caption>", #"id="headed""#, #"id="plain""#, #"id="inner""#])
  func keepsTablesOfData(mark: String) throws {
    let content = try #require(try FixturePage("Markup/tables").article?.content)
    #expect(content.contains(mark))
    #expect(content.ranges(of: "<table").count == 4)
  }

  @Test func leavesTheContentsOfLayoutTables() throws {
    let content = try #require(try FixturePage("Markup/tables").article?.content)
    #expect(content.contains("<p>In the weeks after"))
    #expect(content.contains("<p>Left column</p><p>Right column</p><p>Left foot</p>"))
    #expect(content.contains("<h2>The boats</h2><table id=\"inner\">"))
    #expect(!content.contains("border"))
    #expect(!content.contains("width"))
  }
}
