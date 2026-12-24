import ConformanceRunner
import Foundation
import Testing

/// The conformance ratchet for the W3C XML Conformance Test Suite, on ConformanceRunner: one
/// row per catalog that the suite's `xmlconf.xml` includes, so that together they count every
/// test. Each test either passes or is listed in
/// `Tests/ExpectedFailures/xmlconf/xmlconf/<catalog>.txt`.
@Suite struct XMLConformanceTests {
  static let folders = PackageFolders(containing: #filePath)

  static let suiteFolder = folders.suites.appending(path: "xmlconf/xmlconf")

  static let catalogPaths: [String] = {
    let index = suiteFolder.appending(path: "xmlconf.xml")
    let catalogs = (try? XMLConformanceCatalog(contentsOf: index))?.entitySystemIDs ?? []
    return catalogs.filter { $0.hasSuffix(".xml") }
  }()

  static func ratchet(_ catalogPath: String) -> Ratchet {
    let row = ReportRow(
      name: "xmlconf", area: .xml, suite: "xmlconf", path: "xmlconf/\(catalogPath)")
    return Ratchet(row: row, folders: folders)
  }

  @Test func suiteIsPresent() {
    #expect(!Self.catalogPaths.isEmpty, "Suites/xmlconf is missing: run script/bootstrap")
  }

  @Test(arguments: catalogPaths)
  func conformance(catalogPath: String) throws {
    let catalogURL = Self.suiteFolder.appending(path: catalogPath)
    let catalog = try XMLConformanceCatalog(contentsOf: catalogURL)
    let catalogFolder = catalogURL.deletingLastPathComponent()
    var seen: Set<String> = []
    let results = catalog.cases.map { testCase in
      let id = seen.contains(testCase.id) ? "\(testCase.id) \(testCase.uri)" : testCase.id
      seen.insert(id)
      return CaseResult(id: id, outcome: testCase.outcome(inCatalogFolder: catalogFolder))
    }
    #expect(!results.isEmpty, "\(catalogPath) lists no tests")
    try Self.ratchet(catalogPath).check(results)
  }
}
