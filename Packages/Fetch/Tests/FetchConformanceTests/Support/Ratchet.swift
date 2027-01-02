import ConformanceRunner
import Foundation
import Testing

@testable import FetchTestSupport

/// The conformance ratchet: each upstream test file has a list of the cases expected to fail in
/// `Tests/ExpectedFailures/`, at the file's path in its suite plus `.txt`. A missing list means
/// no expected failures. A failure not on the list fails the run, and so does a listed case
/// that passes, so the lists only shrink.
///
/// `CONFORMANCE_RATCHET=tighten` drops the cases that pass from the lists, and
/// `CONFORMANCE_RATCHET=record` rewrites them; check that the diff only removes lines.
struct Ratchet {
  static let folders = PackageFolders(package: Fixtures.package)

  /// The upstream file, relative to `Suites/`: `wpt/fetch/data-urls/resources/data-urls.json`.
  let upstreamPath: String

  /// Whether the result goes to the repo's conformance report. Files another package already
  /// reports are checked here without being counted twice.
  var isReported = true

  /// The tests upstream has for what is run here, when not the whole file's: part of a file
  /// another package reports.
  var upstreamTotal: Int?

  /// Checks the outcome of every case of the upstream file, in order, through ConformanceRunner,
  /// whose `Ratchet` this shadows in this target. A reported file's tests not run here are
  /// skipped as `not ported N` up to its upstream total, and a repeated name is numbered:
  /// `name`, then `name (2)`.
  func check(
    _ outcomes: [(name: String, passed: Bool)], sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    try check(cases: Self.numbered(outcomes), sourceLocation: sourceLocation)
  }

  /// Checks the outcomes as `check(_:sourceLocation:)` does, running the file again with
  /// `rerun` once when a case failed without being listed: a case that then passes passes,
  /// named as flaky, so a page that fails under load does not fail the run (#2014).
  /// A case with an upstream erratum must fail, and is skipped: a page's own assertion cannot
  /// be corrected and run again.
  func check(
    _ outcomes: [(name: String, passed: Bool)], sourceLocation: SourceLocation = #_sourceLocation,
    retryingWith rerun: () async throws -> [(name: String, passed: Bool)]
  ) async throws {
    var ratchet = ConformanceRunner.Ratchet(row: row(), folders: Self.folders)
    ratchet.isReported = isReported
    let errata = Set(try errata().keys)
    let cases = Self.skipping(errata, in: Self.numbered(outcomes))
    for id in errata where !cases.contains(where: { $0.id == id && $0.outcome == Self.erratumSkip })
    {
      Issue.record(
        "\(id) passes as upstream states it, or names no case: delete its erratum",
        sourceLocation: sourceLocation)
    }
    try await ratchet.check(
      try padded(cases), errata: errata.count, sourceLocation: sourceLocation,
      retryingWith: { try padded(Self.skipping(errata, in: Self.numbered(await rerun()))) })
  }

  private static let erratumSkip = Outcome.skip(
    .other("upstream is wrong, and the correction cannot be stated"))

  /// The cases, those that fail and have an erratum skipped.
  private static func skipping(_ errata: Set<String>, in cases: [CaseResult]) -> [CaseResult] {
    cases.map { result in
      guard errata.contains(result.id), result.outcome != .pass else { return result }
      return CaseResult(id: result.id, outcome: erratumSkip)
    }
  }

  /// Checks cases already numbered, `errata` of them with an upstream erratum applied.
  func check(
    cases: [CaseResult], errata: Int = 0, sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    var ratchet = ConformanceRunner.Ratchet(row: row(), folders: Self.folders)
    ratchet.isReported = isReported
    try ratchet.check(try padded(cases), errata: errata, sourceLocation: sourceLocation)
  }

  /// The cases, then a reported file's tests not run here, skipped as `not ported N` up to its
  /// upstream total.
  private func padded(_ cases: [CaseResult]) throws -> [CaseResult] {
    let total = isReported ? try upstreamTotal(of: row().path, total: cases.count) : cases.count
    let skipped = (0..<max(0, total - cases.count)).map { index in
      CaseResult(id: "not ported \(index + 1)", outcome: .skip(.other("not ported")))
    }
    return cases + skipped
  }

  /// The report row of the upstream file: named after its suite and top directory.
  private func row() -> ReportRow {
    let components = upstreamPath.split(separator: "/", maxSplits: 1).map(String.init)
    let path = components.count > 1 ? components[1] : upstreamPath
    let directory = path.split(separator: "/").first.map(String.init) ?? path
    // The url/ files run here add up with WebURL's in the URL area.
    let area: ReportRow.Area = directory == "url" ? .url : .networking
    // A tentative web-platform-tests file is left out of the site's Standard percentage.
    let standing = components[0] == "wpt" ? CaseStanding(webPlatformTestPath: path) : nil
    return ReportRow(
      name: "\(components[0]) \(directory)", area: area, suite: components[0], path: path,
      spec: Self.spec(ofDirectory: directory), standing: standing)
  }

  /// The upstream file's errata by case ID, from `Tests/UpstreamErrata/`, at the file's path
  /// in its suite plus `.json`: none when it has no list.
  func errata() throws -> [String: Erratum] {
    let file = Self.folders.upstreamErrataList(for: row())
    guard FileManager.default.fileExists(atPath: file.path) else { return [:] }
    let list = try JSONDecoder().decode([Erratum].self, from: Data(contentsOf: file))
    return Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
  }

  /// The browser-specs shortname of the spec a web-platform-tests directory checks, as its
  /// `META.yml` names it: CORS is part of Fetch, and server-sent events part of HTML.
  static func spec(ofDirectory directory: String) -> String? {
    switch directory {
    case "beacon": "beacon"
    case "clear-site-data": "clear-site-data"
    case "client-hints": "client-hints-infrastructure"
    case "content-security-policy": "CSP3"
    case "cookies": "rfc6265bis"
    case "cors": "fetch"
    case "eventsource": "html"
    case "fetch": "fetch"
    case "FileAPI": "FileAPI"
    case "mimesniff": "mimesniff"
    case "referrer-policy": "referrer-policy"
    case "streams": "streams"
    case "subresource-integrity": "sri-2"
    case "url": "url"
    case "websockets": "websockets"
    case "xhr": "xhr"
    default: nil
    }
  }

  /// The outcomes as cases, in order, a repeated name numbered.
  static func numbered(_ outcomes: [(name: String, passed: Bool)]) -> [CaseResult] {
    var seen: [String: Int] = [:]
    return outcomes.map { name, passed in
      seen[name, default: 0] += 1
      let count = seen[name, default: 1]
      let outcome: Outcome =
        passed ? .pass : .fail(expected: "what upstream asserts", actual: "something else")
      return CaseResult(id: count == 1 ? name : "\(name) (\(count))", outcome: outcome)
    }
  }

  /// The tests upstream has in the file: a data file's cases are all of them; a test file
  /// ported by hand has its subtests counted by `WPTSubtests`, and must be listed as run.
  private func upstreamTotal(of path: String, total: Int) throws -> Int {
    if let upstreamTotal { return upstreamTotal }
    guard !path.hasSuffix(".json") else { return total }
    #expect(WPTNotRunYetTests.filesRun.contains(path))
    return max(total, try WPTNotRunYetTests.upstreamTotal(of: path))
  }

  /// One line per case: control characters and non-ASCII written as `\u{…}`.
  static func escaped(_ text: String) -> String {
    text.unicodeScalars.map { scalar in
      (0x20...0x7E).contains(scalar.value)
        ? String(scalar) : "\\u{\(String(scalar.value, radix: 16, uppercase: true))}"
    }.joined()
  }
}
