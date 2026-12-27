import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness

/// The `content-security-policy` files that run whole as a browser would: through
/// `WPTTestharness`, in JavaScriptCore, judged by upstream's `testharness.js`, as
/// `WPTTrustedTypesPageTests` runs `trusted-types/`, each `script` element checked against the
/// page's policies (`PageScriptChecks`) and its nonces hidden when a header delivered one
/// (`PagePolicyDelivery`).
///
/// The directories listed are those whose pages check what a policy does to scripts and
/// nonces, less the files `PortedFiles` reports. A page whose headers come from a
/// `.sub.headers` file is left out: its policy needs wptserve's substitutions, which are not
/// applied to headers, and without it the page would pass or fail for the wrong reason (#3684).
@Suite struct WPTCSPPageTests {
  static let directories = [
    "content-security-policy/nonce-hiding",
    "content-security-policy/script-src",
    "content-security-policy/script-src-attr-elem",
  ]

  /// Every test file in the directories that runs here, one argument each.
  static let files: [String] = directories.flatMap { directory in
    let files = try? WPTTestDirectory(
      path: directory, suiteFolder: WPTNotRunYetTests.suiteFolder,
      fetchedFolders: WPTNotRunYetTests.fetchedFolders
    ).testFiles()
    return (files ?? []).map(\.path).filter { path in
      !PortedFiles.paths.contains(path) && !hasSubstitutedHeaders(path)
    }
  }

  /// The files run here, which `WPTNotRunYetTests` leaves out.
  static var paths: Set<String> { Set(files) }

  private static func hasSubstitutedHeaders(_ path: String) -> Bool {
    let headers = WPTNotRunYetTests.suiteFolder.appending(path: path + ".sub.headers")
    return FileManager.default.fileExists(atPath: headers.path())
  }

  @Test func findsTheTestFiles() {
    #expect(Self.files.contains("content-security-policy/nonce-hiding/nonces.html"))
    #expect(Self.files.count > 50)
  }

  @MainActor
  @Test(arguments: files)
  func file(path: String) throws {
    let suiteFolder = WPTNotRunYetTests.suiteFolder
    let origin = path.contains(".https.") ? TestharnessPage.secureOrigin : TestharnessPage.origin
    let page = TestharnessPage(path: path, root: suiteFolder, origin: origin)
    let headers = suiteFolder.appending(path: path + ".headers")
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: PageSelectors(),
      computedStyle: NoPageComputedStyle(), urls: PageURLs(),
      policyDelivery: PagePolicyDelivery(headersFile: headers),
      scriptPolicy: PageScriptChecks(headersFile: headers))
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
