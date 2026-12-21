import Foundation
import Testing

/// Holds one upstream file or directory to its list of expected failures, and reports it as a
/// row of the repo's conformance report.
///
/// A case that fails or errors without being listed fails the test, and so does a listed case
/// that passes, is skipped, or no longer exists: the list can only shrink. The record for the
/// report is written before the check, so a regression is reported too. The shared switches are
/// in `RatchetEnvironment`.
public struct Ratchet: Sendable {
  public var row: ReportRow
  public var folders: PackageFolders
  public var environment: RatchetEnvironment
  /// Whether the row goes to the conformance report. A file another package already reports
  /// is checked here without being counted twice.
  public var isReported = true

  public init(row: ReportRow, folders: PackageFolders, environment: RatchetEnvironment = .current) {
    self.row = row
    self.folders = folders
    self.environment = environment
  }

  /// A ratchet for the package this source file is in.
  public init(row: ReportRow, filePath: StaticString = #filePath) {
    self.init(row: row, folders: PackageFolders(containing: filePath))
  }

  /// The row's upstream file or directory, in the package's `Suites/`.
  public var upstream: URL { folders.upstream(row) }

  /// Runs every case the adapter finds through `body`, then checks and reports the outcomes. A
  /// case whose body throws is an error. An adapter that throws, or finds no case, is one error.
  ///
  /// A case with an upstream erratum must fail as upstream states it (passing means upstream
  /// now agrees, and the erratum should go), and its outcome is that of the corrected case the
  /// adapter makes from the erratum; without one it is skipped.
  ///
  /// A case that fails without being listed is run once more (`UnexpectedFailureRetry`).
  @discardableResult
  public func run<Adapter: SuiteAdapter>(
    _ adapter: Adapter,
    sourceLocation: SourceLocation = #_sourceLocation,
    _ body: (TestCase<Adapter.Input>) async throws -> Outcome
  ) async throws -> [CaseResult] {
    let errata = try UpstreamErrataList(file: folders.upstreamErrataList(for: row)).read()
    let decisions = try supportDecisions()
    let runner = CaseRunner(
      row: row, adapter: adapter, errata: errata,
      notSupported: DecidedResults.notSupported(decisions))
    var run = await runner.run(body)
    let retry = UnexpectedFailureRetry(listed: try listedFailures())
    let retried = retry.ids(in: run.results)
    if !retried.isEmpty {
      let flaky: [String]
      (run.results, flaky) = retry.merged(run.results, again: await runner.rerun(retried, body))
      printWarnings(flaky)
    }
    try check(
      run.results, errata: run.errataApplied, problems: run.problems, decisions: decisions,
      sourceLocation: sourceLocation)
    return judged(run.results)
  }

  /// Checks and reports outcomes found some other way: for a runner whose cases are only known
  /// once a page has run. The results must be every case of the row, with any errata already
  /// applied; `errata` says how many were. A case the package decided against is reported as
  /// skipped, whatever its outcome.
  public func check(
    _ results: [CaseResult], errata: Int = 0, sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    try check(
      results, errata: errata, problems: [], decisions: try supportDecisions(),
      sourceLocation: sourceLocation)
  }

  /// Checks outcomes found some other way, as `check(_:errata:sourceLocation:)` does, running
  /// the row again with `rerun` once when a case failed without being listed: a case that then
  /// passes passes, named as flaky (`UnexpectedFailureRetry`). For a runner whose page can fail
  /// under load.
  public func check(
    _ results: [CaseResult], errata: Int = 0, sourceLocation: SourceLocation = #_sourceLocation,
    retryingWith rerun: () async throws -> [CaseResult]
  ) async throws {
    let retry = UnexpectedFailureRetry(listed: try listedFailures())
    var results = results
    if !retry.ids(in: results).isEmpty {
      let again = UnexpectedFailureRetry.outcomes(try await rerun())
      let flaky: [String]
      (results, flaky) = retry.merged(results, again: again)
      printWarnings(flaky)
    }
    try check(
      results, errata: errata, problems: [], decisions: try supportDecisions(),
      sourceLocation: sourceLocation)
  }

  /// The cases the row's expected-failure list names.
  private func listedFailures() throws -> Set<String> {
    try ExpectedFailureList(file: folders.expectedFailureList(for: row)).read()
  }

  /// The row's support decisions, from the package's `Tests/SupportDecisions/`.
  private func supportDecisions() throws -> [SupportDecision] {
    try SupportDecisionList(file: folders.supportDecisionList(for: row)).read()
  }

  /// The results as this environment judges them: a case that needs the test server is an
  /// error where the server is meant to be running.
  func judged(_ results: [CaseResult]) -> [CaseResult] {
    guard environment.requiresTestServer else { return results }
    return results.map { result in
      guard result.outcome == .skip(.needsTestServer) else { return result }
      var judged = result
      judged.outcome = .error("needs a test server, and none is running")
      return judged
    }
  }

  private func check(
    _ undecided: [CaseResult], errata: Int, problems: [String], decisions: [SupportDecision],
    sourceLocation: SourceLocation
  ) throws {
    let decided = DecidedResults(undecided, decisions: decisions)
    let problems = problems + decided.problems
    let results = judged(row.standingOfEachCase(decided.results))
    let list = ExpectedFailureList(file: folders.expectedFailureList(for: row))
    let listed = try list.read()
    let tally = Tally(results)
    let kept = try update(list, listed: listed, results: results)
    var recordProblems: [String] = []
    if isReported {
      recordProblems = try record(tally, errata: errata, listed: kept.count)
    }
    printSummary(tally, results: results)
    let verdict = RatchetVerdict(results: results, listed: listed, isStrict: environment.isStrict)
    printWarnings(verdict.warnings)
    for problem in problems + verdict.problems(in: environment.mode) + recordProblems {
      Issue.record("\(row.path): \(problem)", sourceLocation: sourceLocation)
    }
  }

  /// Writes the row's results over the committed ones. A check whose results differ from them
  /// is a problem, and so, in strict mode, is a row with none committed: the file is written
  /// either way, so committing it settles the problem.
  private func record(_ tally: Tally, errata: Int, listed: Int) throws -> [String] {
    let revision = folders.revision(of: row)
    let record = ResultRecord(
      row: row, tally: tally, errata: errata, expectedFailures: listed,
      package: folders.packageName, revision: revision)
    let committed = try record.committed(in: folders.results)
    try record.write(to: folders.results)
    guard environment.mode == .check, committed != record else { return [] }
    if committed != nil {
      return ["its results changed; commit the updated file in Tests/ConformanceResults/"]
    }
    return environment.isStrict ? ["no results committed in Tests/ConformanceResults/"] : []
  }

  /// Rewrites the list when recording or tightening. The list as it stands afterwards, which
  /// the results count.
  private func update(_ list: ExpectedFailureList, listed: Set<String>, results: [CaseResult])
    throws -> Set<String>
  {
    let failing = Set(results.filter(\.outcome.isFailure).map(\.id))
    let kept: Set<String>
    switch environment.mode {
    case .check: return listed
    case .record: kept = failing
    case .tighten: kept = listed.intersection(failing)
    }
    try list.write(kept)
    return kept
  }

  private func printWarnings(_ warnings: [String]) {
    for warning in warnings {
      print("warning: \(row.path): \(warning)")
    }
  }

  private func printSummary(_ tally: Tally, results: [CaseResult]) {
    print(
      "\(row.name) \(row.path): \(tally.passing) of \(tally.total) pass, "
        + "\(tally.errors) errors, \(tally.skipped) skipped")
    guard environment.isVerbose else { return }
    for result in results where result.outcome.isFailure {
      print("  \(result.id): \(result.outcome)")
    }
  }
}
