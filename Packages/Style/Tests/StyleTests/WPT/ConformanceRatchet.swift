import Foundation
import Testing

/// The conformance ratchet for upstream suite files run from the pinned
/// checkout: a list of the cases expected to fail per upstream file, and a
/// check that fails on a case that fails without being listed and on a
/// listed case that passes. A pass count can then only go up.
///
/// The lists are `Tests/ExpectedFailures/<suite>/<path of the upstream
/// file>.txt`, one case name per line. A file with no list has no expected
/// failures. After making more cases pass, run
/// `STYLE_TIGHTEN_RATCHET=1 script/test` to drop them from the lists.
/// Never add a case to a list by hand.
enum ConformanceRatchet {
  /// The pinned web-platform-tests checkout that `script/bootstrap` fetches.
  static let suite = Fixtures.packageFolder.appending(path: "Suites/wpt")

  /// The list of the cases of an upstream file expected to fail.
  static func listFile(_ path: String, suite: String = "wpt") -> URL {
    Fixtures.packageFolder.appending(path: "Tests/ExpectedFailures/\(suite)/\(path).txt")
  }

  /// How many cases of an upstream file are listed as expected to fail.
  static func expectedFailureCount(_ path: String, suite: String = "wpt") -> Int {
    let listed = (try? String(contentsOf: listFile(path, suite: suite), encoding: .utf8)) ?? ""
    return listed.split(separator: "\n").count
  }

  /// Checks the results of upstream files against their lists.
  ///
  /// - Parameters:
  ///   - results: For each upstream file, relative to the root of its
  ///     suite, every case's name and whether it failed.
  ///   - suite: The suite's folder in `Suites/`, which is also the lists'
  ///     folder in `Tests/ExpectedFailures/`.
  static func check(
    _ results: [String: [(name: String, failed: Bool)]],
    suite: String = "wpt",
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let environment = ProcessInfo.processInfo.environment
    let isTightening = environment["STYLE_TIGHTEN_RATCHET"] != nil
    for (path, cases) in results.sorted(by: { $0.key < $1.key }) {
      let listFile = Self.listFile(path, suite: suite)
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
