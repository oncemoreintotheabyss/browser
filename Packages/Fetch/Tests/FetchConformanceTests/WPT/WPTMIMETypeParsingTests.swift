import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import Testing
import WPTPageFetching
import WPTTestharness

@testable import Fetch
@testable import FetchTestSupport

/// web-platform-tests' `mimesniff/mime-types/parsing.any.js`, run whole through
/// `WPTTestharness` (#1022): it fetches its two data files from wptserve (`WPTPageFetcher`),
/// then registers a "(Blob/File)" subtest per case, which the bindings' `Blob` and `File`
/// decide, and a "(Request/Response)" subtest per case whose input may be a header value.
///
/// Reported here: "Loading data…", every "(Blob/File)" subtest, and the "(Request/Response)"
/// subtests whose input is not a header value (a code point above U+00FF, or NUL, LF, or CR),
/// which Fetch's header value check decides. `MIMESniffing` ports the other
/// "(Request/Response)" subtests and reports the file's upstream total, so these count only
/// themselves. A subtest the page did not register fails, so the count does not shrink.
///
/// A "(Blob/File)" subtest with an upstream erratum must fail as upstream states it, and is
/// judged by the erratum's correction, the File API's type, which the page's `Blob` and
/// `File` must give (`PageBlobTypes`).
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTMIMETypeParsingTests {
  static let upstreamFile = "mimesniff/mime-types/parsing.any.js"
  static let loadingData = "Loading data…"

  @MainActor
  @Test func page() async throws {
    let page = TestharnessPage(
      path: Self.upstreamFile, root: Fixtures.package.appending(path: "Suites/wpt"))
    let results = try await page.runAgainstWPTServer()
    var passes: [String: [Bool]] = [:]
    for result in results.caseResults {
      passes[result.id, default: []].append(!result.outcome.isFailure && result.outcome.isRun)
    }
    let outcomes = try Self.names().map { name in
      var passed = false
      if passes[name]?.isEmpty == false { passed = passes[name]?.removeFirst() ?? false }
      return (name: Ratchet.escaped(name), passed: passed)
    }
    let ratchet = Ratchet(upstreamPath: "wpt/\(Self.upstreamFile)", upstreamTotal: outcomes.count)
    var errata = try ratchet.errata()
    var cases = Ratchet.numbered(outcomes)
    var corrections: [(index: Int, correction: BlobTypeCorrection)] = []
    for index in cases.indices {
      guard let erratum = errata.removeValue(forKey: cases[index].id) else { continue }
      #expect(cases[index].outcome != .pass, "\(cases[index].id) passes: delete its erratum")
      let decoded = try erratum.corrected(as: BlobTypeCorrection.self)
      let correction = try #require(decoded)
      corrections.append((index: index, correction: correction))
    }
    #expect(errata.isEmpty, "Errata that name no case: \(errata.keys.sorted())")
    let types = try PageBlobTypes.types(of: corrections.map(\.correction.input))
    for (correction, pageTypes) in zip(corrections, types) {
      let expected = correction.correction.output
      let outcome = Outcome.comparing(
        expected: [expected, expected].joined(separator: " "),
        actual: pageTypes.joined(separator: " "))
      cases[correction.index] = CaseResult(id: cases[correction.index].id, outcome: outcome)
    }
    try ratchet.check(cases: cases, errata: corrections.count)
  }

  /// An erratum's correction: the type the File API gives a Blob and a File made with `input`.
  struct BlobTypeCorrection: Decodable {
    let input: String
    let output: String
  }

  /// The subtests reported here, in the order the page registers them.
  static func names() throws -> [String] {
    var names = [loadingData]
    for fileName in ["mime-types.json", "generated-mime-types.json"] {
      for input in try inputs(in: "mimesniff/mime-types/resources/\(fileName)") {
        names.append(input + " (Blob/File)")
        if isHeaderValueError(input) { names.append(input + " (Request/Response)") }
      }
    }
    return names
  }

  /// The inputs of a data file's cases, skipping its headings.
  static func inputs(in path: String) throws -> [String] {
    let json = try JSONSerialization.jsonObject(with: Fixtures.wptData(path))
    let elements = try #require(json as? [Any])
    return elements.compactMap { ($0 as? [String: Any])?["input"] as? String }
  }

  /// What the file's `isByteCompatible` calls "incompatible" or "header-value-error": no
  /// leading or trailing HTTP whitespace, and a code point above U+00FF, or NUL, LF, or CR.
  static func isHeaderValueError(_ input: String) -> Bool {
    let whitespace: Set<Unicode.Scalar> = ["\t", "\n", "\r", " "]
    let scalars = input.unicodeScalars
    if let first = scalars.first, whitespace.contains(first) { return false }
    if let last = scalars.last, whitespace.contains(last) { return false }
    return scalars.contains { $0.value > 0xFF || ["\0", "\n", "\r"].contains($0) }
  }
}
