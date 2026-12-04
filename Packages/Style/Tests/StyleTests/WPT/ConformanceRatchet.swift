import Foundation
import Testing

/// The conformance ratchet for web-platform-tests files run from the
/// pinned checkout: a list of the cases expected to fail per upstream
/// file, and a check that fails on a case that fails without being listed
/// and on a listed case that passes. A pass count can then only go up.
///
/// The lists are `Tests/ExpectedFailures/wpt/<path of the upstream
/// file>.txt`, one case name per line. A file with no list has no expected
/// failures. After making more cases pass, run
/// `STYLE_TIGHTEN_RATCHET=1 script/test` to drop them from the lists.
/// Never add a case to a list by hand.
enum ConformanceRatchet {
  /// The pinned web-platform-tests checkout that `script/bootstrap` fetches.
  static let suite = Fixtures.packageFolder.appending(path: "Suites/wpt")

  /// Checks the results of upstream files against their lists.
  ///
  /// - Parameter results: For each upstream file, relative to the root of
  ///   web-platform-tests, every case's name and whether it failed.
  static func check(
    _ results: [String: [(name: String, failed: Bool)]],
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let environment = ProcessInfo.processInfo.environment
    let isTightening = environment["STYLE_TIGHTEN_RATCHET"] != nil
    for (path, cases) in results.sorted(by: { $0.key < $1.key }) {
      let listFile = Fixtures.packageFolder.appending(
        path: "Tests/ExpectedFailures/wpt/\(path).txt")
      let failures = Set(cases.filter(\.failed).map(\.name))
      if environment["STYLE_RECORD_RATCHET"] != nil, !failures.isEmpty {
        // Only for a newly added upstream folder: lists what fails now.
        try FileManager.default.createDirectory(
          at: listFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try failures.sorted().map { $0 + "\n" }.joined()
          .write(to: listFile, atomically: true, encoding: .utf8)
      }
      let listed = (try? String(contentsOf: listFile, encoding: .utf8)) ?? ""
      let expected = Set(listed.split(separator: "\n").map(String.init))
      let unexpectedFailures = failures.subtracting(expected).sorted()
      #expect(
        unexpectedFailures == [], "\(path): failed without being listed",
        sourceLocation: sourceLocation)
      let unexpectedPasses = expected.subtracting(failures).sorted()
      if isTightening, !unexpectedPasses.isEmpty {
        let remaining = expected.intersection(failures).sorted()
        if remaining.isEmpty {
          try FileManager.default.removeItem(at: listFile)
        } else {
          try remaining.map { $0 + "\n" }.joined().write(
            to: listFile, atomically: true, encoding: .utf8)
        }
      } else {
        #expect(
          unexpectedPasses == [], "\(path): listed as failing, and passes",
          sourceLocation: sourceLocation)
      }
    }
  }
}
