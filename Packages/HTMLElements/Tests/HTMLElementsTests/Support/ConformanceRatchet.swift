import Foundation
import Testing

/// Holds one upstream test file to its list of expected failures.
///
/// The list lives in `Tests/ExpectedFailures/<upstream file>.txt`, one
/// subtest name per line, sorted. A subtest that fails without being listed
/// is an error, and so is a listed one that passes: the list can only shrink.
///
/// To rewrite the lists from the current results, run the tests with the
/// environment variable `HTMLELEMENTS_RECORD_EXPECTED_FAILURES=1`.
struct ConformanceRatchet {
  /// The outcome of one upstream subtest.
  struct Result {
    var name: String
    var passed: Bool
  }

  /// The upstream test file in web-platform-tests' `url` folder, for
  /// example `a-element.html`.
  var upstreamFile: String

  private var expectedFailuresFile: URL {
    URLDataFiles.packageDirectory
      .appending(path: "Tests/ExpectedFailures", directoryHint: .isDirectory)
      .appending(path: "\(upstreamFile).txt", directoryHint: .notDirectory)
  }

  /// Checks `results` against the expected failures. `upstreamTotal` is how
  /// many subtests the upstream file has, when some of them are not run.
  func verify(
    _ results: [Result],
    upstreamTotal: Int? = nil,
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let failures = Set(results.filter { !$0.passed }.map(\.name))
    let passes = Set(results.filter(\.passed).map(\.name))
    let passing = results.count { $0.passed }
    print("\(upstreamFile): \(passing) of \(results.count) subtests pass")
    try ConformanceResult(
      name: "wpt url a and area",
      area: .urlAndEncoding,
      suite: "wpt",
      path: "url/\(upstreamFile)",
      passing: passing,
      total: results.count,
      upstreamTotal: upstreamTotal ?? results.count,
      expectedFailures: (try? loadExpectedFailures())?.count ?? 0
    ).write()

    if ProcessInfo.processInfo.environment["HTMLELEMENTS_RECORD_EXPECTED_FAILURES"] == "1" {
      try record(failures)
      return
    }

    let expectedFailures = try loadExpectedFailures()
    for name in failures.subtracting(expectedFailures).sorted() {
      Issue.record("Unexpected failure in \(upstreamFile): \(name)", sourceLocation: sourceLocation)
    }
    for name in expectedFailures.intersection(passes).subtracting(failures).sorted() {
      Issue.record(
        "Unexpected pass in \(upstreamFile), remove it from the expected failures: \(name)",
        sourceLocation: sourceLocation
      )
    }
    for name in expectedFailures.subtracting(passes).subtracting(failures).sorted() {
      Issue.record(
        "Expected failure names no subtest in \(upstreamFile): \(name)",
        sourceLocation: sourceLocation
      )
    }
  }

  private func loadExpectedFailures() throws -> Set<String> {
    let text = try String(contentsOf: expectedFailuresFile, encoding: .utf8)
    return Set(text.split(separator: "\n").map(String.init))
  }

  private func record(_ failures: Set<String>) throws {
    let text = failures.sorted().map { $0 + "\n" }.joined()
    try text.write(to: expectedFailuresFile, atomically: true, encoding: .utf8)
  }

  /// Makes a subtest name fit on one line of an expected-failures file:
  /// everything outside printable ASCII, and the backslash, is written as a
  /// `\u{...}` escape.
  static func escaped(_ name: String) -> String {
    var escaped = ""
    for scalar in name.unicodeScalars {
      if (0x20...0x7E).contains(scalar.value), scalar != "\\" {
        escaped.unicodeScalars.append(scalar)
      } else {
        escaped += "\\u{\(String(scalar.value, radix: 16, uppercase: true))}"
      }
    }
    return escaped
  }
}
