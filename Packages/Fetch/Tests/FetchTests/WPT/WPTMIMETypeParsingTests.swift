import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import Testing
import WPTTestharness

@testable import Fetch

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
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"), .timeLimit(.minutes(5)))
struct WPTMIMETypeParsingTests {
  static let upstreamFile = "mimesniff/mime-types/parsing.any.js"
  static let loadingData = "Loading data…"

  @MainActor
  @Test func page() async throws {
    let server = try #require(WPTServer.current)
    let page = TestharnessPage(
      path: Self.upstreamFile, root: Fixtures.package.appending(path: "Suites/wpt"))
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), headerRules: PageHeaderRules(), urls: PageURLs(),
      forms: PageForms(), mimeTypes: PageMIMETypes(), encodings: PageEncodings(),
      fetcher: try WPTPageFetcher(pageURL: page.url, server: server))
    var passes: [String: [Bool]] = [:]
    for result in results.caseResults {
      passes[result.id, default: []].append(!result.outcome.isFailure && result.outcome.isRun)
    }
    let outcomes = try Self.names().map { name in
      var passed = false
      if passes[name]?.isEmpty == false { passed = passes[name]?.removeFirst() ?? false }
      return (name: Ratchet.escaped(name), passed: passed)
    }
    try Ratchet(upstreamPath: "wpt/\(Self.upstreamFile)", upstreamTotal: outcomes.count)
      .check(outcomes)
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
