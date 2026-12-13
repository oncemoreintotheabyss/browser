import ConformanceRunner
import Foundation
import Testing

/// Holds one upstream test file to its list of expected failures, through
/// ConformanceRunner's `Ratchet`.
///
/// The list lives in `Tests/ExpectedFailures/wpt/<path in
/// web-platform-tests>.txt`, one case name per line, sorted. A case that
/// fails without being listed is an error, and so is a listed case that
/// passes: the list can only shrink. `CONFORMANCE_RATCHET=tighten` drops
/// the cases that pass, and `CONFORMANCE_RATCHET=record` rewrites the lists.
struct ConformanceRatchet {
  /// The outcome of one upstream case.
  struct Result {
    var name: String
    var passed: Bool
  }

  static let folders = PackageFolders(package: ConformanceSuite.packageDirectory)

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

  /// Checks `results` against the expected failures. `upstreamTotal` is how
  /// many subtests the upstream file has, when some of them are not run:
  /// those are skipped, named `not ported 1`, `not ported 2`, and so on. A
  /// repeated name is numbered: `name`, then `name (2)`.
  func verify(
    _ results: [Result],
    upstreamTotal: Int? = nil,
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    var seen: [String: Int] = [:]
    let cases = results.map { result in
      seen[result.name, default: 0] += 1
      let count = seen[result.name, default: 1]
      return CaseResult(
        id: count == 1 ? result.name : "\(result.name) (\(count))",
        outcome: result.passed
          ? .pass : .fail(expected: "what upstream asserts", actual: "something else"))
    }
    let missing = max(0, (upstreamTotal ?? results.count) - results.count)
    let skipped = (0..<missing).map { index in
      CaseResult(id: "not ported \(index + 1)", outcome: .skip(.other("not ported")))
    }
    let row = ReportRow(
      name: reportName, area: .urlAndEncoding, suite: "wpt", path: reportedPath)
    try Ratchet(row: row, folders: Self.folders)
      .check(cases + skipped, sourceLocation: sourceLocation)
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
