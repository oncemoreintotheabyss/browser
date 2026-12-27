import Foundation
import Testing

@testable import ConformanceRunner

struct PackageFoldersTests {
  @Test func twoChecksOfOneFileKeepTheirListsApart() {
    let folders = Fixtures.packageFolders()
    let tokenize = folders.keepingLists(under: "Tokenize").expectedFailureList(for: SampleCase.row)
    let reject = folders.keepingLists(under: "Reject").expectedFailureList(for: SampleCase.row)
    #expect(tokenize.path().hasSuffix("ExpectedFailures/Tokenize/sample/data/cases.json.txt"))
    #expect(reject.path().hasSuffix("ExpectedFailures/Reject/sample/data/cases.json.txt"))
  }

  @Test func listsThePathsASuiteHasListsFor() throws {
    let folders = Fixtures.packageFolders()
    #expect(try folders.listedPaths(inSuite: "sample") == ["data/cases.json"])
  }

  @Test func aSuiteWithNoListsHasNoListedPaths() throws {
    let folders = Fixtures.packageFolders()
    #expect(try folders.listedPaths(inSuite: "none").isEmpty)
  }

  @Test func aPackageKeepsItsCoverageGapListsInItsTestsAndItsDecisionsBesideThem() {
    let package = URL(filePath: "/Packages/Style", directoryHint: .isDirectory)
    let folders = PackageFolders(package: package)
    #expect(folders.coverageGaps.path() == "/Packages/Style/Tests/CoverageGaps/")
    #expect(folders.decisions.path() == "/Packages/Style/decisions/")
  }

  @Test func keepingListsApartLeavesTheOtherFoldersAlone() {
    let folders = Fixtures.packageFolders()
    let tokenize = folders.keepingLists(under: "Tokenize")
    #expect(tokenize.upstreamErrata == folders.upstreamErrata)
    #expect(tokenize.results == folders.results)
    #expect(tokenize.suites == folders.suites)
  }
}
