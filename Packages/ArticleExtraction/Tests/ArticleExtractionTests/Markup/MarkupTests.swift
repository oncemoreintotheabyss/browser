import ArticleExtraction
import Testing

@Suite struct MarkupTests {
  @Test func leavesOutWhatOnlySaysHowThePageLooks() throws {
    let content = try #require(try FixturePage("Markup/looks").article?.content)
    #expect(
      content.contains(#"<p>Styled blue and big and <span lang="fr">le quai</span>.</p>"#))
    #expect(!content.contains("<center>"))
    #expect(
      content.contains(
        #"<figure><img src="https://example.com/bridge.jpg" alt="The bridge" width="640" height="480">"#
      ))
    #expect(content.contains(#"<figcaption class="caption">"#))
  }

  @Test func keepsWhatLinksLeadTo() throws {
    let content = try #require(try FixturePage("Markup/looks").article?.content)
    #expect(content.contains(##"<a href="#note">1</a>"##))
    #expect(content.contains(#"<div id="note"><p>Measured at noon.</p></div>"#))
  }

  @Test(arguments: [
    "<p>First of a run.<br>Same paragraph.</p>",
    "<p>Second of a <b>run</b>.</p>",
    "<p>Third of a run.</p>",
    "<p>One verse<br>and another</p>",
    "<p>Before the break.</p><p>After the break.</p>",
    "<p>Bare text.</p><ul><li>An item</li></ul><p>Text after a list.</p>",
  ])
  func makesParagraphsOfTextBetweenLineBreaks(paragraphs: String) throws {
    let content = try #require(try FixturePage("Markup/line-breaks").article?.content)
    #expect(content.contains(paragraphs))
    #expect(!content.contains("<p><br></p>"))
  }

  @Test(arguments: [
    "<pre><code class=\"language-swift\">let level = 4\n\nprint(level)</code></pre>",
    #"<blockquote cite="https://example.com/mayor"><p>Stay upstairs.</p></blockquote>"#,
    #"<ol start="3"><li>Three</li><li>Four<ul><li>Four and a half</li></ul></li></ol>"#,
    "<dl><dt>Sill</dt><dd>The foot of a window.</dd></dl>",
    ##"<sup id="ref-1"><a href="#note-1">1</a></sup>"##,
    #"<li id="note-1">"#,
  ])
  func keepsCodeQuotationsListsAndFootnotes(part: String) throws {
    let content = try #require(try FixturePage("Markup/kept-as-is").article?.content)
    #expect(content.contains(part))
  }

  @Test func keepsAFormulaThatThePageHidesBehindItsPicture() throws {
    let content = try #require(try FixturePage("Markup/kept-as-is").article?.content)
    #expect(
      content.contains(#"<math alttext="h = 4"><mi>h</mi><mo>=</mo><mn>4</mn></math> held"#))
    #expect(!content.contains("formula.svg"))
  }
}
