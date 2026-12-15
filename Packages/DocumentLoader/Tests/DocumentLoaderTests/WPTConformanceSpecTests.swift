import ConformanceRunner
import Testing

/// Which spec each of this package's rows names, by its shortname in w3c/browser-specs.
@Suite struct WPTConformanceSpecTests {
  @Test func aFileOfTheEncodingFolderNamesTheEncodingStandard() {
    #expect(WPTConformance.row("encoding/page.html").spec == "encoding")
  }

  @Test func aFileOfTheHTMLFolderNamesTheHTMLStandard() {
    #expect(WPTConformance.row("html/syntax/charset/page.html").spec == "html")
    #expect(WPTConformance.row("html/syntax/parsing-html-fragments/page.html").spec == "html")
  }

  /// html5lib's encoding tests check HTML's encoding sniffing algorithm.
  @Test func anHTML5LibFileNamesTheHTMLStandard() {
    #expect(WPTConformance.row(suite: "html5lib-tests", "encoding/tests1.dat").spec == "html")
  }

  @Test func aFileOfTheMIMESniffingFolderNamesTheMIMESniffingStandard() {
    let row = WPTConformance.row("mimesniff/page.html", name: "wpt mimesniff", area: .networking)

    #expect(row.spec == "mimesniff")
  }

  @Test func aFileOfAnyOtherFolderNamesNoSpec() {
    #expect(WPTConformance.row("css/page.html").spec == nil)
  }
}
