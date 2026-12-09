import Foundation
import Testing

/// The conformance ratchet for the web-platform-tests files that can be run
/// from their data: a list of the cases expected to fail per upstream file,
/// and a check that fails on a case that fails without being listed and on
/// a listed case that passes. A pass count can then only go up.
///
/// The lists are `Tests/ExpectedFailures/wpt/<path of the upstream
/// file>.txt`, one case name per line. A file with no list has no expected
/// failures. After making more cases pass, run
/// `SELECTORS_TIGHTEN_RATCHET=1 script/test` to drop them from the lists.
/// Never add a case to a list by hand.
enum ConformanceRatchet {
  /// The package's folder.
  static let packageFolder = Fixtures.folder
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// The pinned web-platform-tests checkout that `script/bootstrap` fetches.
  static let suite = packageFolder.appending(path: "Suites/wpt")

  /// Checks the cases of one upstream file against its list.
  ///
  /// - Parameters:
  ///   - path: The upstream file, relative to the root of web-platform-tests.
  ///   - cases: Every case's name.
  ///   - failures: The names of the cases that failed.
  static func check(path: String, cases: [String], failures: Set<String>) throws {
    #expect(
      WPTNotRunYetTests.filesRun.contains(path),
      "\(path) is run: list it in WPTNotRunYetTests.filesRun, so it is not reported as not run yet")
    let listFile = packageFolder.appending(path: "Tests/ExpectedFailures/wpt/\(path).txt")
    let listed = (try? String(contentsOf: listFile, encoding: .utf8)) ?? ""
    let expected = Set(listed.split(separator: "\n").map(String.init))

    print("wpt/\(path): \(cases.count - failures.count) / \(cases.count) passing")
    #expect(!cases.isEmpty, "\(path) has no cases")
    try ConformanceResult(
      name: "wpt css/selectors",
      area: .css,
      suite: "wpt",
      path: path,
      passing: cases.count - failures.count,
      total: cases.count,
      // Every file the ratchet checks is run whole.
      upstreamTotal: cases.count,
      expectedFailures: expected.count
    ).write()

    let unexpectedFailures = failures.subtracting(expected).sorted()
    #expect(unexpectedFailures == [], "\(path): failed without being listed")

    let unexpectedPasses = expected.subtracting(failures).sorted()
    if ProcessInfo.processInfo.environment["SELECTORS_TIGHTEN_RATCHET"] != nil {
      let remaining = expected.intersection(failures).sorted()
      let text = remaining.map { $0 + "\n" }.joined()
      try text.write(to: listFile, atomically: true, encoding: .utf8)
    } else {
      #expect(unexpectedPasses == [], "\(path): listed as failing, and passes")
    }
  }
}
