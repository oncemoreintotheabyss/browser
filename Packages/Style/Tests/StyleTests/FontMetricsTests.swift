import DocumentParser
import Style
import Testing
import Typesetting

/// Font-relative units with real metrics: `Tests/Fixtures/FontMetrics/`,
/// styled like the document fixtures but with `Typesetting`'s
/// `FixedWidthTextMeasurer`, whose numbers are the same on every machine.
struct FontMetricsTests {
  @Test(arguments: Fixtures.names(in: "FontMetrics", withExtension: "html"))
  func fontRelativeUnitsUseTheFontsMetrics(name: String) throws {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text("FontMetrics/\(name).html"))
    let styled = StyleResolver.styleDocument(
      document.dom,
      document: root,
      environment: DocumentFixtureTests.environment,
      textMeasurer: FixedWidthTextMeasurer()
    )
    try Fixtures.expectGolden(styled.dump(dom: document.dom), at: "FontMetrics/\(name).styled")
  }

  /// With the system's fonts, the metrics are the font's:
  /// `Tests/Fixtures/SystemFontMetrics/ex-and-cap.html`. Exact values
  /// differ between OS versions, so only their relations are checked.
  @Test
  func systemFontsGiveTheirOwnMetrics() throws {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text("SystemFontMetrics/ex-and-cap.html"))
    let styled = StyleResolver.styleDocument(
      document.dom, document: root, environment: DocumentFixtureTests.environment,
      textMeasurer: TextMeasurer())
    let paragraph = try #require(
      document.dom.descendants(of: root).first { document.dom.localName(of: $0) == "p" })
    let style = try #require(styled.style(of: paragraph))
    let xHeight = try #require(style.width.lengthPercentage?.resolved(against: 0))
    let capHeight = try #require(style.height.lengthPercentage?.resolved(against: 0))
    #expect(xHeight > 30 && xHeight < capHeight && capHeight < 100)
    #expect(xHeight != 50)
  }
}
