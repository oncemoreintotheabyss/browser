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
  @discardableResult
  public func run<Adapter: SuiteAdapter>(
    _ adapter: Adapter,
    sourceLocation: SourceLocation = #_sourceLocation,
    _ body: (TestCase<Adapter.Input>) async throws -> Outcome
  ) async throws -> [CaseResult] {
    let results = await outcomes(of: adapter, body)
    try check(results, sourceLocation: sourceLocation)
    return results
  }

  /// Checks and reports outcomes found some other way: for a runner whose cases are only known
  /// once a page has run. The results must be every case of the row.
  public func check(
    _ results: [CaseResult], sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let list = ExpectedFailureList(file: folders.expectedFailureList(for: row))
    let listed = try list.read()
    let tally = Tally(results)
    try record(tally, listed: listed.count)
    printSummary(tally, results: results)
    let verdict = RatchetVerdict(results: results, listed: listed, isStrict: environment.isStrict)
    try update(list, listed: listed, results: results)
    for warning in verdict.warnings {
      print("warning: \(row.path): \(warning)")
    }
    for problem in verdict.problems(in: environment.mode) {
      Issue.record("\(row.path): \(problem)", sourceLocation: sourceLocation)
    }
  }

  private func outcomes<Adapter: SuiteAdapter>(
    of adapter: Adapter, _ body: (TestCase<Adapter.Input>) async throws -> Outcome
  ) async -> [CaseResult] {
    let cases: [TestCase<Adapter.Input>]
    do {
      cases = try adapter.cases()
    } catch {
      return [CaseResult(id: row.path, outcome: .error("could not read the cases: \(error)"))]
    }
    guard !cases.isEmpty else {
      return [CaseResult(id: row.path, outcome: .error("no cases: was the suite fetched?"))]
    }
    var results: [CaseResult] = []
    for testCase in cases {
      let outcome: Outcome
      do {
        outcome = try await body(testCase)
      } catch {
        outcome = .error("\(error)")
      }
      results.append(CaseResult(id: testCase.id, outcome: outcome))
    }
    return results
  }

  private func record(_ tally: Tally, listed: Int) throws {
    let revision = (try? folders.revision(ofSuite: row.suite)) ?? "not fetched"
    try ResultRecord(
      row: row, tally: tally, expectedFailures: listed, package: folders.packageName,
      revision: revision
    ).write(to: folders.results)
  }

  private func update(_ list: ExpectedFailureList, listed: Set<String>, results: [CaseResult])
    throws
  {
    let failing = Set(results.filter(\.outcome.isFailure).map(\.id))
    switch environment.mode {
    case .check: return
    case .record: try list.write(failing)
    case .tighten: try list.write(listed.intersection(failing))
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
