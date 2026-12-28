import ConformanceRunner
import Foundation
import Testing

/// One case of an upstream test file and whether it passed. It shadows ConformanceRunner's
/// `Outcome` in this target; `result` turns it into a `CaseResult`.
struct Outcome {
  var name: String
  var passed: Bool

  var result: CaseResult {
    CaseResult(
      id: name,
      outcome: passed ? .pass : .fail(expected: "what upstream asserts", actual: "something else"))
  }
}

/// The conformance ratchet, on ConformanceRunner, whose `Ratchet` this shadows in this target:
/// each upstream test file or folder has a list of the cases expected to fail in
/// `Tests/ExpectedFailures/`, at its path in `Suites/` plus `.txt`. A missing list means no
/// expected failures. A failure not on the list fails the run, and so does a listed case that
/// passes, so the lists only shrink.
///
/// `CONFORMANCE_RATCHET=tighten` drops the cases that pass from the lists, and
/// `CONFORMANCE_RATCHET=record` rewrites them; check that the diff only removes lines.
struct Ratchet {
  static let folders = PackageFolders(package: Suite.package)

  /// The row of the repo's conformance report, such as `http-state parser`, or nil for cases
  /// ported from an upstream file rather than read from it, which are checked but not reported.
  let name: String?

  /// The suite's folder in `Suites/`, such as `http-state`.
  let suite: String

  /// The upstream file or folder inside the suite, such as `tests/data/parser`.
  let path: String

  /// How many tests upstream has for `path`, run here or not; nil when every one is run. The
  /// cases not run are skipped, named `not ported 1`, `not ported 2`, and so on.
  var upstreamTotal: Int?

  /// The browser-specs shortname of the spec `path` checks: the cookie draft for http-state and
  /// web-platform-tests' `cookies` folder, the API of the folder for the other two folders, and
  /// none for the Public Suffix List, which browser-specs does not list.
  var spec: String? {
    if suite == "http-state" { return "rfc6265bis" }
    guard suite == "wpt" else { return nil }
    switch path.split(separator: "/").first {
    case "cookies": return "rfc6265bis"
    case "cookiestore": return "cookiestore"
    case "storage-access-api": return "storage-access"
    default: return nil
    }
  }

  /// The report row of `path`.
  var row: ReportRow {
    // A tentative web-platform-tests file is left out of the site's Standard percentage.
    let standing = suite == "wpt" ? CaseStanding(webPlatformTestPath: path) : nil
    return ReportRow(
      name: name ?? "not reported", area: .networking, suite: suite, path: path, spec: spec,
      standing: standing)
  }

  /// Checks every case's outcome and reports the counts, `errata` of the outcomes being of a
  /// case an upstream erratum corrects.
  func check(
    _ outcomes: [Outcome], errata: Int = 0, sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let missing = max(0, (upstreamTotal ?? outcomes.count) - outcomes.count)
    let skipped = (0..<missing).map { index in
      CaseResult(id: "not ported \(index + 1)", outcome: .skip(.other("not ported")))
    }
    var ratchet = ConformanceRunner.Ratchet(row: row, folders: Self.folders)
    ratchet.isReported = name != nil
    try ratchet.check(
      Self.numbered(outcomes) + skipped, errata: errata, sourceLocation: sourceLocation)
  }

  /// The errata of `path` by case ID, from `Tests/UpstreamErrata/`: none when it has no list.
  func errata() throws -> [String: Erratum] {
    let file = Self.folders.upstreamErrataList(for: row)
    guard FileManager.default.fileExists(atPath: file.path) else { return [:] }
    let list = try JSONDecoder().decode([Erratum].self, from: Data(contentsOf: file))
    return Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
  }

  /// The outcomes as cases, a repeated name numbered as `WPTSubtestCases` numbers a repeated
  /// subtest: `name`, then `name (2)`. An upstream file can hold the same input twice.
  static func numbered(_ outcomes: [Outcome]) -> [CaseResult] {
    var seen: [String: Int] = [:]
    return outcomes.map { outcome in
      seen[outcome.name, default: 0] += 1
      let count = seen[outcome.name, default: 1]
      let result = outcome.result
      guard count > 1 else { return result }
      return CaseResult(id: "\(result.id) (\(count))", outcome: result.outcome)
    }
  }
}
