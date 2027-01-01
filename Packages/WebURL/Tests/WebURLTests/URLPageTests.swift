import ConformanceRunner
import DocumentURLs
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness

/// The files of web-platform-tests' `url` folder that test the `URL` class itself, run whole
/// as a browser would: through `WPTTestharness`, in JavaScriptCore with its `URL` class over
/// this package's parser (`PageURLs`) and its `URLSearchParams` over FormEncoding
/// (`PageForms`) and TextEncoding's UTF-8 (`PageEncodings`), judged by upstream's
/// `testharness.js`.
///
/// A subtest the page does not register (`historical.any.js` tests `location` only where
/// there is one) is skipped, and the harness's own case is added when it did not complete
/// cleanly.
@Suite struct URLPageTests {
  static let files = [
    "historical.any.js",
    "url-searchparams.any.js",
    "url-statics-parse.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(name: String) throws {
    let path = "url/" + name
    let suiteFolder = WPTNotRunYetTests.directory.suiteFolder
    let page = TestharnessPage(path: path, root: suiteFolder)
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), urls: PageURLs(), forms: PageForms(),
      encodings: PageEncodings())
    let harnessID = TestharnessResults.harnessCaseID
    let subtests = results.caseResults.filter { $0.id != harnessID }
    let (matched, unknownNames) = try WPTPortedFile(
      file: WPTTestFile(
        path: path, suiteFolder: suiteFolder, fetchedFolders: WPTNotRunYetTests.fetchedFolders)
    ).matched(subtests.map { (name: $0.id, outcome: $0.outcome) }, notPorted: Self.notRegistered)
    let harness = results.caseResults.filter { $0.id == harnessID }
    let row = ReportRow(name: "wpt url", area: .url, suite: "wpt", path: path, spec: "url")
    try Ratchet(row: row, folders: ConformanceRatchet.folders).check(matched + harness)
    #expect(unknownNames.isEmpty, "\(path): no upstream subtest is named \(unknownNames)")
  }

  /// Why a subtest has no outcome.
  static let notRegistered = SkipReason.other("not registered by the page")
}
