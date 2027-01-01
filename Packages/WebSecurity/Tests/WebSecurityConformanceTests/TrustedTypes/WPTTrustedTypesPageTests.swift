import ConformanceRunner
import JavaScriptCoreEngine
import PageStyle
import Testing
import WPTSubtests
import WPTTestharness

/// Web-platform-tests' `trusted-types` files, run whole as a browser would: through
/// `WPTTestharness`, in JavaScriptCore with its Trusted Types bindings, judged by upstream's
/// `testharness.js`, the bindings enforcing this package's Trusted Types checks over the
/// page's Content Security Policies (`PageTrustedTypes`): its `<meta>` elements' and those of
/// the headers served with it (`TestharnessPage.servedHeaders`). Those policies' other checks
/// run too, as `WPTCSPPageTests` has them.
///
/// What a page fetches is answered from the checkout (`CheckoutFetcher`), so a test server's
/// handlers and reports are missing: those subtests fail and are on the expected-failure
/// lists. A subtest the page does not register is skipped, and the harness's own case is
/// added when it did not complete cleanly.
@Suite struct WPTTrustedTypesPageTests {
  static let directory = "trusted-types"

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
    #expect(Self.files.count > 200)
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
      trustedTypes: PageTrustedTypes(servedHeaders: headers),
      policyDelivery: PagePolicyDelivery(servedHeaders: headers),
      eventHandlerAttributes: PageHandlerChecks(servedHeaders: headers),
      webSockets: PageWebSockets(servedHeaders: headers),
      scriptPolicy: PageScriptChecks(servedHeaders: headers),
      requestPolicy: PageRequestChecks(servedHeaders: headers),
      fetcher: CheckoutFetcher(page: page))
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
      .check(Self.numbered(run + notRegistered))
  }

  /// The cases named on one line, a repeated name numbered, `name (2)`, `name (3)`, as
  /// `WPTSubtestCases` numbers them, so each has an ID of its own on a line of its own.
  static func numbered(_ cases: [CaseResult]) -> [CaseResult] {
    var seen: [String: Int] = [:]
    return cases.map { result in
      let id = CaseID.oneLine(result.id)
      seen[id, default: 0] += 1
      let count = seen[id, default: 1]
      return CaseResult(id: count == 1 ? id : "\(id) (\(count))", outcome: result.outcome)
    }
  }
}
