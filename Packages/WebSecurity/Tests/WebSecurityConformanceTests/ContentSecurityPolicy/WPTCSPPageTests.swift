import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import PageStyle
import Testing
import WPTSubtests
import WPTTestharness

/// The `content-security-policy` files that run whole as a browser would: through
/// `WPTTestharness`, in JavaScriptCore, judged by upstream's `testharness.js`, as
/// `WPTTrustedTypesPageTests` runs `trusted-types/`, each `script` element checked against the
/// page's policies (`PageScriptChecks`), as is each event handler content attribute
/// (`PageHandlerChecks`) and each request its window makes (`PageRequestChecks`,
/// `PageWebSockets`), and its nonces hidden when a header delivered one
/// (`PagePolicyDelivery`). The style its scripts read is Style's, less the inline styles its
/// policies block (`PageComputedStyle`). What it fetches is answered from the checkout
/// (`CheckoutFetcher`), so a page that needs a redirect or a handler the server runs fails.
///
/// The directories listed are those whose pages check what a policy does to scripts,
/// styles, event handlers, nonces, and requests, less the files `PortedFiles` and
/// `EmbeddedEnforcementConformanceTests` report. A page's header policies are those of the
/// headers served with it, a `.sub.headers` file's with wptserve's substitutions applied
/// (`TestharnessPage.servedHeaders`). A page in another encoding than UTF-8 is left out.
@Suite struct WPTCSPPageTests {
  static let directories = [
    "content-security-policy/base-uri",
    "content-security-policy/blob",
    "content-security-policy/child-src",
    "content-security-policy/connect-src",
    "content-security-policy/default-src",
    "content-security-policy/embedded-enforcement",
    "content-security-policy/font-src",
    "content-security-policy/form-action",
    "content-security-policy/frame-ancestors",
    "content-security-policy/frame-src",
    "content-security-policy/generic",
    "content-security-policy/img-src",
    "content-security-policy/inheritance",
    "content-security-policy/media-src",
    "content-security-policy/meta",
    "content-security-policy/navigation",
    "content-security-policy/nonce-hiding",
    "content-security-policy/object-src",
    "content-security-policy/plugin-types",
    "content-security-policy/report-hash",
    "content-security-policy/reporting",
    "content-security-policy/reporting-api",
    "content-security-policy/resource-hints",
    "content-security-policy/sandbox",
    "content-security-policy/script-src",
    "content-security-policy/script-src-attr-elem",
    "content-security-policy/securitypolicyviolation",
    "content-security-policy/strict-dynamic-url",
    "content-security-policy/style-src",
    "content-security-policy/style-src-attr-elem",
    "content-security-policy/svg",
    "content-security-policy/unsafe-hashes",
    "content-security-policy/url-hashes",
    "content-security-policy/webrtc",
    "content-security-policy/xslt",
  ]

  /// Every test file in the directories that runs here, one argument each.
  static let files: [String] = {
    let runElsewhere = PortedFiles.paths.union(EmbeddedEnforcementConformanceTests.paths)
    return directories.flatMap { directory in
      let files = try? WPTTestDirectory(
        path: directory, suiteFolder: WPTNotRunYetTests.suiteFolder,
        fetchedFolders: WPTNotRunYetTests.fetchedFolders
      ).testFiles()
      return (files ?? []).map(\.path).filter { !runElsewhere.contains($0) && isUTF8($0) }
    }
  }()

  /// The files run here, which `WPTNotRunYetTests` leaves out.
  static var paths: Set<String> { Set(files) }

  /// Whether the page is UTF-8: `TestharnessPage` reads no other encoding yet (#3704).
  private static func isUTF8(_ path: String) -> Bool {
    let page = WPTNotRunYetTests.suiteFolder.appending(path: path)
    guard let data = try? Data(contentsOf: page) else { return false }
    return String(data: data, encoding: .utf8) != nil
  }

  @Test func findsTheTestFiles() {
    #expect(Self.files.contains("content-security-policy/nonce-hiding/nonces.html"))
    let substituted =
      "content-security-policy/script-src/"
      + "script-src-multiple-policies-one-using-hashing-algorithms.html"
    #expect(Self.files.contains(substituted))
    #expect(Self.files.count > 50)
  }

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    let suiteFolder = WPTNotRunYetTests.suiteFolder
    let origin = path.contains(".https.") ? TestharnessPage.secureOrigin : TestharnessPage.origin
    let page = TestharnessPage(path: path, root: suiteFolder, origin: origin)
    let headers = page.servedHeaders
    let inlineStyles = PageInlineStyles(servedHeaders: headers)
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: PageSelectors(),
      computedStyle: PageComputedStyle(inlineStyles: inlineStyles),
      headerRules: PermissiveHeaderRules(),
      urls: PageURLs(), forms: PageForms(), encodings: PageEncodings(),
      styleDeclarations: PageStyleDeclarations(),
      baseURLs: PageBaseURLs(servedHeaders: headers),
      policyDelivery: PagePolicyDelivery(servedHeaders: headers),
      eventHandlerAttributes: PageHandlerChecks(servedHeaders: headers),
      inlineStyles: inlineStyles,
      webSockets: PageWebSockets(servedHeaders: headers),
      scriptPolicy: PageScriptChecks(servedHeaders: headers),
      requestPolicy: PageRequestChecks(servedHeaders: headers),
      fetcher: CheckoutFetcher(page: page))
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
