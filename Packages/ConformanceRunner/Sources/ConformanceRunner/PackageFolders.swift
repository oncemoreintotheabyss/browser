import Foundation

/// The folders of the package whose ratchet runs: where its suites, lists, and results are.
public struct PackageFolders: Sendable {
  /// The package's name, as the report shows it.
  public var packageName: String
  /// `Suites/`, where `script/bootstrap` links each pinned suite.
  public var suites: URL
  /// `Tests/ExpectedFailures/`: one list per upstream file, at `<suite>/<path>.txt`.
  public var expectedFailures: URL
  /// `Tests/UpstreamErrata/`: one list per upstream file, at `<suite>/<path>.json`.
  public var upstreamErrata: URL
  /// `Tests/SupportDecisions/`: one list per upstream file, at `<suite>/<path>.json`.
  public var supportDecisions: URL
  /// `Tests/ConformanceResults/`: each row's results, committed beside its expected-failure
  /// list, where the conformance site reads them.
  public var results: URL
  /// `Tests/Fixtures/`, where a home-grown row's tests are, at `<suite>/<path>`.
  public var fixtures: URL
  /// `Tests/CoverageGaps/`: a coverage check's gap lists, at `<check>/<module>.txt`.
  public var coverageGaps: URL
  /// `decisions/`, the package's design and support decisions, which a gap list may name.
  public var decisions: URL

  /// The folders as given. The errata default to `UpstreamErrata/`, the support decisions to
  /// `SupportDecisions/`, the fixtures to `Fixtures/`, and the coverage gaps to `CoverageGaps/`,
  /// beside the expected failures; the decisions to `decisions/`, beside `Tests/`.
  public init(
    packageName: String, suites: URL, expectedFailures: URL, upstreamErrata: URL? = nil,
    supportDecisions: URL? = nil, results: URL, fixtures: URL? = nil, coverageGaps: URL? = nil,
    decisions: URL? = nil
  ) {
    self.packageName = packageName
    self.suites = suites
    self.expectedFailures = expectedFailures
    let tests = expectedFailures.deletingLastPathComponent()
    self.upstreamErrata =
      upstreamErrata ?? tests.appending(path: "UpstreamErrata", directoryHint: .isDirectory)
    self.supportDecisions =
      supportDecisions ?? tests.appending(path: "SupportDecisions", directoryHint: .isDirectory)
    self.results = results
    self.fixtures = fixtures ?? tests.appending(path: "Fixtures", directoryHint: .isDirectory)
    self.coverageGaps =
      coverageGaps ?? tests.appending(path: "CoverageGaps", directoryHint: .isDirectory)
    self.decisions =
      decisions
      ?? tests.deletingLastPathComponent().appending(path: "decisions", directoryHint: .isDirectory)
  }

  /// The folders of the package at `folder`.
  public init(package folder: URL) {
    self.init(
      packageName: folder.lastPathComponent,
      suites: folder.appending(path: "Suites", directoryHint: .isDirectory),
      expectedFailures: folder.appending(
        path: "Tests/ExpectedFailures", directoryHint: .isDirectory),
      results: folder.appending(path: "Tests/ConformanceResults", directoryHint: .isDirectory)
    )
  }

  /// The folders of the nearest package above a source file: pass `#filePath`.
  public init(containing filePath: StaticString) {
    var folder = URL(filePath: "\(filePath)").deletingLastPathComponent()
    while !FileManager.default.fileExists(
      atPath: folder.appending(path: "Package.swift").path(percentEncoded: false))
    {
      precondition(folder.path(percentEncoded: false) != "/", "No Package.swift above \(filePath)")
      folder = folder.deletingLastPathComponent()
    }
    self.init(package: folder)
  }

  /// These folders for one of several checks of the same upstream files, such as a lexer's
  /// `Tokenize` and `Reject`: its lists are `Tests/ExpectedFailures/<name>/<suite>/<path>.txt`,
  /// so each check keeps a list of its own.
  public func keepingLists(under name: String) -> PackageFolders {
    var folders = self
    folders.expectedFailures = expectedFailures.appending(
      path: name, directoryHint: .isDirectory)
    return folders
  }

  /// The upstream paths that have an expected-failure list in `suite`, sorted. A runner that
  /// checks a row per directory checks these too, so a list whose directory left upstream is
  /// found.
  public func listedPaths(inSuite suite: String) throws -> [String] {
    let folder = expectedFailures.appending(path: suite, directoryHint: .isDirectory)
    let path = folder.path(percentEncoded: false)
    guard FileManager.default.fileExists(atPath: path) else { return [] }
    return try FileManager.default.subpathsOfDirectory(atPath: path)
      .filter { $0.hasSuffix(".txt") }
      .map { String($0.dropLast(4)) }
      .sorted()
  }

  /// The pinned revision of a suite: `script/fetch-suite` links `Suites/<suite>` to a cache
  /// folder named after the commit (or version) it fetched.
  public func revision(ofSuite suite: String) throws -> String {
    let link = suites.appending(path: suite).path(percentEncoded: false)
    let destination = try FileManager.default.destinationOfSymbolicLink(atPath: link)
    return URL(filePath: destination).lastPathComponent
  }

  /// A file or directory inside a suite, or, for a home-grown row, inside `Tests/Fixtures/`.
  public func upstream(_ row: ReportRow) -> URL {
    let folder = row.isHomeGrown ? fixtures : suites
    return folder.appending(path: row.suite).appending(path: row.path)
  }

  /// The revision a row's record names: its suite's pinned one, `home-grown` for a home-grown
  /// row, or `not fetched` when the suite is not there.
  func revision(of row: ReportRow) -> String {
    if row.isHomeGrown { return "home-grown" }
    return (try? revision(ofSuite: row.suite)) ?? "not fetched"
  }

  /// The expected-failure list of a row: `Tests/ExpectedFailures/<suite>/<path>.txt`.
  public func expectedFailureList(for row: ReportRow) -> URL {
    expectedFailures.appending(path: row.suite).appending(path: row.path + ".txt")
  }

  /// The upstream errata of a row: `Tests/UpstreamErrata/<suite>/<path>.json`.
  public func upstreamErrataList(for row: ReportRow) -> URL {
    upstreamErrata.appending(path: row.suite).appending(path: row.path + ".json")
  }

  /// The support decisions of a row: `Tests/SupportDecisions/<suite>/<path>.json`.
  public func supportDecisionList(for row: ReportRow) -> URL {
    supportDecisions.appending(path: row.suite).appending(path: row.path + ".json")
  }
}
