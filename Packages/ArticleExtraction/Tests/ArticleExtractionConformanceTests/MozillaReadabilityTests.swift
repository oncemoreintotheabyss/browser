import ConformanceRunner
import Testing

/// Mozilla's test pages, checked twice: whole, which the conformance site reports, and by
/// the article's words alone, which is the check to steer by. An exact match also asks for
/// Mozilla's own way of writing the markup, so a good article can fail it.
@Suite struct MozillaReadabilityTests {
  static let folders = PackageFolders(containing: #filePath)
  static let wordFolders = {
    var folders = Self.folders.keepingLists(under: "Words")
    // Every decision so far is about the metadata, which this check does not look at.
    folders.supportDecisions.append(path: "Words")
    return folders
  }()

  @Test(arguments: try ReadabilityTestPage.names(in: folders))
  func page(name: String) throws {
    let page = try ReadabilityTestPage(name: name, folders: Self.folders)
    try Ratchet(row: page.row, folders: Self.folders).check(page.results)
  }

  @Test(arguments: try ReadabilityTestPage.names(in: wordFolders))
  func words(name: String) throws {
    let page = try ReadabilityTestPage(name: name, folders: Self.folders)
    var ratchet = Ratchet(row: page.row, folders: Self.wordFolders)
    ratchet.isReported = false
    try ratchet.check([page.wordsResult])
  }
}
