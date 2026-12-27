import ConformanceRunner
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness

/// The `content-security-policy` files that run whole as a browser would: through
/// `WPTTestharness`, in JavaScriptCore, judged by upstream's `testharness.js`, as
/// `WPTTrustedTypesPageTests` runs `trusted-types/`.
///
/// Only files that need nothing but the bindings are listed: nothing is served and the page
/// enforces no Content Security Policy on its own scripts, so a file that checks what a policy
/// blocks would pass or fail for the wrong reason.
@Suite struct WPTCSPPageTests {
  static let files = [
    "content-security-policy/nonce-hiding/nonces.html"
  ]

  /// The files run here, which `WPTNotRunYetTests` leaves out.
  static var paths: Set<String> { Set(files) }

  @MainActor
  @Test(arguments: files)
  func file(path: String) throws {
    let suiteFolder = WPTNotRunYetTests.suiteFolder
    let page = TestharnessPage(path: path, root: suiteFolder)
    let headers = suiteFolder.appending(path: path + ".headers")
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: PageSelectors(),
      computedStyle: NoPageComputedStyle(),
      policyDelivery: PagePolicyDelivery(headersFile: headers))
    let file = WPTTestFile(
      path: path, suiteFolder: suiteFolder, fetchedFolders: WPTNotRunYetTests.fetchedFolders)
    let counted = try WPTSubtestCounter().count(file)
    let run = results.caseResults.filter(\.outcome.isRun)
    let notRegistered = counted.names.dropFirst(results.subtests.count).map {
      CaseResult(
        id: $0.isEmpty ? "(unnamed)" : $0, outcome: .skip(WPTTrustedTypesPageTests.notRegistered))
    }
    let directory = "content-security-policy"
    let row = ReportRow(
      name: "wpt \(directory)", area: .networking, suite: "wpt", path: path,
      spec: Ratchet.spec(ofDirectory: directory),
      standing: CaseStanding(webPlatformTestPath: path))
    try ConformanceRunner.Ratchet(row: row, folders: Ratchet.folders)
      .check(WPTTrustedTypesPageTests.numbered(run + notRegistered))
  }
}
