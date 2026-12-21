import ConformanceRunner
import Foundation
import Testing
import WPTSubtests

/// The package's conformance ratchets, on ConformanceRunner: each upstream file is held to its
/// list of expected failures in `Tests/ExpectedFailures/`, at its path in its suite plus
/// `.txt`, and reported in the row of its suite and folder under "Encoding", or "HTML" for
/// fragment parsing (see the package's Decisions), unless it says otherwise.
enum WPTConformance {
  static let folders = PackageFolders(containing: #filePath)

  static let suiteFolder = folders.suites.appending(path: "wpt")

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = [
    "encoding", "html/syntax/charset", "html/syntax/parsing-html-fragments",
    "html/syntax/xmldecl", "mimesniff/mime-types",
  ]

  static let fixtures = folders.expectedFailures.deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// The row of a file, by its path in its suite: "wpt html/syntax/charset".
  static func row(
    suite: String = "wpt", _ path: String, name: String? = nil, area: ReportRow.Area? = nil
  ) -> ReportRow {
    let folder = path.split(separator: "/").dropLast().joined(separator: "/")
    return ReportRow(
      name: name ?? "\(suite) \(folder)", area: area ?? Self.area(of: path), suite: suite,
      path: path, spec: spec(suite: suite, path: path))
  }

  /// The browser-specs shortname of the spec a file checks: html5lib's encoding tests check
  /// HTML's encoding sniffing algorithm, and a web-platform-tests file checks the spec of its
  /// top folder.
  static func spec(suite: String, path: String) -> String? {
    if suite == "html5lib-tests" { return "html" }
    switch path.split(separator: "/").first {
    case "encoding": return "encoding"
    case "html": return "html"
    case "mimesniff": return "mimesniff"
    default: return nil
    }
  }

  /// Fragment parsing is HTML's; every other file here checks which encoding a document is
  /// decoded with.
  static func area(of path: String) -> ReportRow.Area {
    path.hasPrefix("html/syntax/parsing-html-fragments/") ? .html : .encoding
  }

  /// Checks and reports a web-platform-tests file ported by hand. Each upstream subtest, found
  /// by name, has the outcome of the ported case of the same name, and a subtest not ported is
  /// skipped for `reason`; a ported case upstream has no subtest for fails the test. A file in
  /// which `WPTSubtests` finds no named subtest (a reftest, a page that registers its tests
  /// once its frames load, or one test named by the page's title) is its ported cases.
  static func checkPorted(
    _ path: String,
    outcomes: [(name: String, outcome: Outcome)],
    row: ReportRow? = nil,
    sourceLocation: SourceLocation = #_sourceLocation,
    notPorted reason: SkipReason = .needsScripting
  ) throws {
    let file = WPTTestFile(path: path, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders)
    let matched = try WPTPortedFile(file: file).matched(outcomes, notPorted: reason)
    let ratchet = Ratchet(row: row ?? Self.row(path), folders: folders)
    try ratchet.check(matched.results, sourceLocation: sourceLocation)
    for id in matched.unknownNames {
      Issue.record("\(path): no upstream subtest is named \(id)", sourceLocation: sourceLocation)
    }
  }

  /// A pass, or a failure that says what upstream expects.
  static func outcome(_ passed: Bool, expected: String = "what upstream asserts") -> Outcome {
    passed ? .pass : .fail(expected: expected, actual: "something else")
  }
}
