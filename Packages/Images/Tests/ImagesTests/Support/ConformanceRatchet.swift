import Foundation
import Testing

/// Checks one upstream file's results against its list of expected failures,
/// `Tests/ExpectedFailures/<upstream path>.txt`, one case name per line. No
/// file means none. An unlisted failure is an issue, and so is a listed case
/// that passes, so the list can only shrink.
struct ConformanceRatchet {
  /// The upstream file relative to the suite's root, for example
  /// "mimesniff/mime-types/resources/mime-types.json".
  let upstream: String

  /// Each case's name, and what went wrong or `nil` when it passed.
  func check(_ results: [(name: String, failure: String?)]) throws {
    let expected = try expectedFailures()
    let failed = results.filter { $0.failure != nil }
    for result in failed where !expected.contains(result.name) {
      Issue.record("\(upstream): unexpected failure: \(result.name): \(result.failure ?? "")")
    }
    let failedNames = Set(failed.map(\.name))
    for name in expected.subtracting(failedNames).sorted() {
      Issue.record("\(upstream): passes or is gone, remove it from the list: \(name)")
    }
    print("CONFORMANCE \(upstream): \(results.count - failed.count)/\(results.count) passing")
  }

  private func expectedFailures() throws -> Set<String> {
    let url = Fixtures.package.appending(path: "Tests/ExpectedFailures/\(upstream).txt")
    guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return [] }
    let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
    return Set(lines.map(String.init))
  }
}
