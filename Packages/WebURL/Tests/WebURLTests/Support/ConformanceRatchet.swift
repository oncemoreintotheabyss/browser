import Foundation
import Testing

/// Holds one upstream test file to its list of expected failures.
///
/// The list lives in `Tests/WebURLTests/ExpectedFailures/<upstream file>.txt`,
/// one case name per line, sorted. A case that fails without being listed is
/// an error, and so is a listed case that passes: the list can only shrink.
///
/// To rewrite the lists from the current results, run the tests with the
/// environment variable `WEBURL_RECORD_EXPECTED_FAILURES=1`.
struct ConformanceRatchet {
  /// The outcome of one upstream case.
  struct Result {
    var name: String
    var passed: Bool
  }

  /// The upstream file name, for example `urltestdata.json`, or a test file
  /// such as `url-origin.any.js` or `failure.html` that is run on its own.
  var upstreamFile: String

  /// The web-platform-tests directory the file is in: `url` or `urlpattern`.
  var directory = "url"

  /// The row of the conformance report the results add up in.
  var reportName = "wpt url"

  /// Where the upstream file is in web-platform-tests: data files are in
  /// the directory's `resources`, test files in the directory itself.
  private var reportedPath: String {
    upstreamFile.hasSuffix(".json")
      ? "\(directory)/resources/\(upstreamFile)" : "\(directory)/\(upstreamFile)"
  }

  private var expectedFailuresFile: URL {
    ConformanceSuite.packageDirectory
      .appending(path: "Tests/WebURLTests/ExpectedFailures", directoryHint: .isDirectory)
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
    print("\(upstreamFile): \(results.count { $0.passed }) of \(results.count) cases pass")
    try ConformanceResult(
      name: reportName,
      area: .urlAndEncoding,
      suite: "wpt",
      path: reportedPath,
      passing: results.count { $0.passed },
      total: results.count,
      // Most ratchets run their whole upstream file.
      upstreamTotal: upstreamTotal ?? results.count,
      expectedFailures: (try? loadExpectedFailures())?.count ?? 0
    ).write()

    if ProcessInfo.processInfo.environment["WEBURL_RECORD_EXPECTED_FAILURES"] == "1" {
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
        "Expected failure names no case in \(upstreamFile): \(name)",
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

  /// Makes a case name that fits on one line of an expected-failures file:
  /// everything outside printable ASCII, and the backslash, is written as a
  /// `\u{...}` escape.
  static func caseName(_ parts: String...) -> String {
    let joined = parts.joined(separator: " | ")
    var name = ""
    for scalar in joined.unicodeScalars {
      if (0x20...0x7E).contains(scalar.value), scalar != "\\" {
        name.unicodeScalars.append(scalar)
      } else {
        name += "\\u{\(String(scalar.value, radix: 16, uppercase: true))}"
      }
    }
    return name
  }
}
