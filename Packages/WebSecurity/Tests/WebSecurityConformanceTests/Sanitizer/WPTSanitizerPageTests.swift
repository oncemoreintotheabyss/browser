import ConformanceRunner
import JavaScriptCoreEngine
import PageStyle
import Testing
import WPTSubtests
import WPTTestharness

/// Web-platform-tests' `sanitizer-api` files, run whole as a browser would: through
/// `WPTTestharness`, in JavaScriptCore with its `Sanitizer` class, judged by upstream's
/// `testharness.js`, the class configured by this package's `SanitizerConfig`
/// (`PageSanitizing`).
///
/// `setHTML()` and `parseHTML()` parse with the configuration `PageSanitizing` gives the
/// parser (`ParserSanitizerConfiguration`). Its `fetch()` is answered from the checkout as
/// wptserve would (`CheckoutFetcher`), so the tree-construction pages read their `.sub.dat`
/// cases. A subtest the page does not register is skipped,
/// and the harness's own case is added when it did not complete cleanly.
@Suite struct WPTSanitizerPageTests {
  static let directory = "sanitizer-api"

  /// Every test file in the directory, one argument each.
  static let files: [String] = {
    let files = try? WPTTestDirectory(
      path: directory, suiteFolder: WPTNotRunYetTests.suiteFolder,
      fetchedFolders: WPTNotRunYetTests.fetchedFolders
    ).testFiles()
    return (files ?? []).map(\.path)
  }()

  /// The files run here, which `WPTNotRunYetTests` leaves out.
  static var paths: Set<String> { Set(files) }

  /// Why a subtest has no outcome.
  static let notRegistered = SkipReason.other("not registered by the page")

  @Test func findsTheTestFiles() {
    #expect(Self.files.count > 40)
  }

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    let suiteFolder = WPTNotRunYetTests.suiteFolder
    let origin = path.contains(".https.") ? TestharnessPage.secureOrigin : TestharnessPage.origin
    let page = TestharnessPage(path: path, root: suiteFolder, origin: origin)
    let headers = page.servedHeaders
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: PageSelectors(),
      computedStyle: NoPageComputedStyle(), headerRules: PermissiveHeaderRules(),
      urls: PageURLs(), forms: PageForms(), encodings: PageEncodings(),
      trustedTypes: PageTrustedTypes(servedHeaders: headers), sanitizing: PageSanitizing(),
      webSockets: PageWebSockets(servedHeaders: headers), fetcher: CheckoutFetcher(page: page))
    let file = WPTTestFile(
      path: path, suiteFolder: suiteFolder, fetchedFolders: WPTNotRunYetTests.fetchedFolders)
    let counted = try WPTSubtestCounter().count(file)
    let run = results.caseResults.filter(\.outcome.isRun)
    let notRegistered = counted.names.dropFirst(results.subtests.count).map {
      CaseResult(id: $0.isEmpty ? "(unnamed)" : $0, outcome: .skip(Self.notRegistered))
    }
    let row = ReportRow(
      name: "wpt \(Self.directory)", area: .networking, suite: "wpt", path: path,
      spec: Ratchet.spec(ofDirectory: Self.directory),
      standing: CaseStanding(webPlatformTestPath: path))
    try ConformanceRunner.Ratchet(row: row, folders: Ratchet.folders)
      .check(WPTTrustedTypesPageTests.numbered(run + notRegistered))
  }

}
