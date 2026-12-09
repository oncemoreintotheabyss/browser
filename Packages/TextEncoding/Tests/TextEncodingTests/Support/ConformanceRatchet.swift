import Foundation
import Testing

/// The outcome of one conformance case.
struct ConformanceCaseResult {
  let name: String
  /// What went wrong, or `nil` when the case passed.
  let failure: String?
}

/// Holds the results for one upstream test file against that file's list of
/// expected failures.
///
/// The list is `Tests/Fixtures/ExpectedFailures/<upstream path>.txt`, one case
/// name per line; no file means no expected failures. A failure that is not
/// listed is an issue, and so is a listed case that passes or no longer
/// exists, so a list can only shrink.
struct ConformanceRatchet {
  /// The upstream test file, relative to the suite's root, for example
  /// "encoding/textdecoder-fatal.any.js".
  let upstream: String

  /// How many unexpected results to report one by one before summarizing.
  private static let reportLimit = 10

  func check(_ results: [ConformanceCaseResult]) throws {
    #expect(
      WPTFilesRun.paths.contains(upstream),
      "\(upstream) is run: list it in WPTFilesRun, so it is not reported as not run yet")
    let expectedFailures = try expectedFailures()
    let failed = results.filter { $0.failure != nil }
    let failedNames = Set(failed.map(\.name))
    try ConformanceResult(
      name: "wpt encoding",
      area: .urlAndEncoding,
      suite: "wpt",
      path: upstream,
      passing: results.count - failed.count,
      total: results.count,
      // Every ratchet runs its whole upstream file.
      upstreamTotal: results.count,
      expectedFailures: expectedFailures.count
    ).write()

    let unexpectedFailures = failed.filter { !expectedFailures.contains($0.name) }
    for result in unexpectedFailures.prefix(Self.reportLimit) {
      Issue.record("\(upstream): unexpected failure: \(result.name): \(result.failure ?? "")")
    }
    #expect(
      unexpectedFailures.isEmpty, "\(upstream): \(unexpectedFailures.count) unexpected failures")

    let unexpectedPasses = expectedFailures.subtracting(failedNames).sorted()
    for name in unexpectedPasses.prefix(Self.reportLimit) {
      Issue.record(
        "\(upstream): expected failure passes or is gone; remove it from the list: \(name)")
    }
    #expect(unexpectedPasses.isEmpty, "\(upstream): \(unexpectedPasses.count) unexpected passes")

    print("CONFORMANCE \(upstream): \(results.count - failed.count)/\(results.count) passing")
  }

  private func expectedFailures() throws -> Set<String> {
    let url = Fixtures.root.appending(path: "ExpectedFailures/\(upstream).txt")
    guard FileManager.default.fileExists(atPath: url.path) else { return [] }
    let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
    return Set(lines.map(String.init))
  }
}
