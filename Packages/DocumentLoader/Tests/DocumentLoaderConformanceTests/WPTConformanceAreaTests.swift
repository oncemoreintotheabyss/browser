import ConformanceRunner
import Testing

/// Which area of the conformance report each of this package's rows lands in.
@Suite struct WPTConformanceAreaTests {
  @Test func aFileAboutADocumentsEncodingIsReportedUnderEncoding() {
    #expect(WPTConformance.row("html/syntax/charset/page.html").area == .encoding)
    #expect(WPTConformance.row(suite: "html5lib-tests", "encoding/tests1.dat").area == .encoding)
  }

  @Test func aFragmentParsingFileIsReportedUnderHTML() {
    let path = "html/syntax/parsing-html-fragments/tokenizer-modes-001.html"

    #expect(WPTConformance.row(path).area == .html)
  }

  @Test func anAreaGivenOutrightWins() {
    #expect(WPTConformance.row("mimesniff/page.html", area: .networking).area == .networking)
  }
}
