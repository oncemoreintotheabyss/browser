import Foundation
import Layout
import Testing

/// Lays out every case in `Tests/Fixtures/cases/` and compares the fragment
/// tree, as text, with the file beside the case.
@Suite struct LayoutCaseTests {
  @Test(arguments: LayoutCaseFile.cases)
  func laysOutAsExpected(file: LayoutCaseFile) throws {
    try file.expect(try file.load().dump())
  }

  @Test(arguments: LayoutCaseFile.cases + LayoutCaseFile.boxTrees)
  func saysWhereItCameFrom(file: LayoutCaseFile) throws {
    let layoutCase = try file.load()

    #expect(!layoutCase.description.isEmpty)
    #expect(
      layoutCase.source == "own"
        || layoutCase.source.hasPrefix("wpt 81d7e265a21b36ca4e752e6359d2024d8fffba78 css/")
        || layoutCase.source.hasPrefix("CSS 2, section ")
    )
  }

  @Test func findsTheCases() {
    #expect(!LayoutCaseFile.cases.isEmpty)
    #expect(!LayoutCaseFile.boxTrees.isEmpty)
  }
}
