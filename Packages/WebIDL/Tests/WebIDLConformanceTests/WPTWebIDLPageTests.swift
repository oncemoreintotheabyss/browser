import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import PageStyle
import Testing
import WPTSubtests
import WPTTestharness

/// web-platform-tests' `webidl` directory, which tests the Web IDL ECMAScript binding rules
/// (exceptions, conversions, legacy extended attributes), each page run whole as a browser
/// would: through `WPTTestharness`, in JavaScriptCore with its hand-written DOM bindings, judged
/// by upstream's `testharness.js`. The generated bindings (#444) will be measured the same way.
///
/// Its `element.style` is Style's (`PageStyleDeclarations`). Nothing is served, and the page
/// has no URL parser, selector engine, or computed style, so subtests
/// that need them fail and are on the expected-failure lists. A subtest the page does not
/// register is skipped, and the harness's own case is added when it did not complete cleanly.
@Suite struct WPTWebIDLPageTests {
  static let directory = "webidl"
  static let row = "wpt webidl"
  static let suiteFolder = ConformanceSuite.root.appending(path: "wpt")

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = ["common", "interfaces", "resources", "webidl"]

  /// Every test file in the directory, one argument each.
  static let files: [String] = {
    let files = try? WPTTestDirectory(
      path: directory, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders
    ).testFiles()
    return (files ?? []).map(\.path)
  }()

  /// Why a subtest has no outcome.
  static let notRegistered = SkipReason.other("not registered by the page")

  @Test func findsTheTestFiles() {
    #expect(Self.files.count > 40)
  }

  @MainActor
  @Test(arguments: files)
  func file(path: String) throws {
    let origin = path.contains(".https.") ? TestharnessPage.secureOrigin : TestharnessPage.origin
    let page = TestharnessPage(path: path, root: Self.suiteFolder, origin: origin)
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), styleDeclarations: PageStyleDeclarations())
    let file = WPTTestFile(
      path: path, suiteFolder: Self.suiteFolder, fetchedFolders: Self.fetchedFolders)
    let counted = try WPTSubtestCounter().count(file)
    let run = results.caseResults.filter(\.outcome.isRun)
    let notRegistered = counted.names.dropFirst(results.subtests.count).map {
      CaseResult(id: $0.isEmpty ? "(unnamed)" : $0, outcome: .skip(Self.notRegistered))
    }
    let row = ReportRow(
      name: Self.row, area: .javaScript, suite: "wpt", path: path, spec: "webidl")
    try Ratchet(row: row, folders: ConformanceSuite.folders)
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
