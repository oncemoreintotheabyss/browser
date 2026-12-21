/// Runs an adapter's cases through a package's closure, applying the row's upstream errata.
struct CaseRunner<Adapter: SuiteAdapter> {
  typealias Body = (TestCase<Adapter.Input>) async throws -> Outcome

  /// The outcomes, how many errata applied, and what was wrong with the errata.
  struct Run {
    var results: [CaseResult] = []
    var errataApplied = 0
    var problems: [String] = []
  }

  let row: ReportRow
  let adapter: Adapter
  let errata: [Erratum]
  /// The cases decided against, with where: they are not run.
  var notSupported: [String: String] = [:]

  func run(_ body: Body) async -> Run {
    let cases: [TestCase<Adapter.Input>]
    do {
      cases = try adapter.cases()
    } catch {
      return failedDiscovery("could not read the cases: \(error)")
    }
    guard !cases.isEmpty else { return failedDiscovery("no cases: was the suite fetched?") }
    let errataByID = Dictionary(errata.map { ($0.id, $0) }) { first, _ in first }
    var run = Run()
    for testCase in cases {
      if let decision = notSupported[testCase.id] {
        let outcome = Outcome.skip(.notSupported(decision: decision))
        run.results.append(
          CaseResult(id: testCase.id, outcome: outcome, standing: testCase.standing))
        continue
      }
      let erratum = errataByID[testCase.id]
      let outcome = await self.outcome(
        of: testCase, erratum: erratum, body, problems: &run.problems)
      run.results.append(
        CaseResult(id: testCase.id, outcome: outcome, standing: testCase.standing))
      run.errataApplied += erratum == nil ? 0 : 1
    }
    let ids = Set(cases.map(\.id))
    for erratum in errata where !ids.contains(erratum.id) {
      run.problems.append("An erratum names no case: \(erratum.id)")
    }
    return run
  }

  /// Runs the cases with these IDs again, as `run` runs them, for their outcomes by ID.
  func rerun(_ ids: Set<String>, _ body: Body) async -> [String: Outcome] {
    guard let cases = try? adapter.cases() else { return [:] }
    let errataByID = Dictionary(errata.map { ($0.id, $0) }) { first, _ in first }
    var outcomes: [String: Outcome] = [:]
    var problems: [String] = []
    for testCase in cases where ids.contains(testCase.id) && notSupported[testCase.id] == nil {
      outcomes[testCase.id] = await outcome(
        of: testCase, erratum: errataByID[testCase.id], body, problems: &problems)
    }
    return outcomes
  }

  private func failedDiscovery(_ message: String) -> Run {
    Run(results: [CaseResult(id: row.path, outcome: .error(message))])
  }

  /// An erratum's case must fail as upstream states it, and is judged against the correction.
  private func outcome(
    of testCase: TestCase<Adapter.Input>, erratum: Erratum?, _ body: Body,
    problems: inout [String]
  ) async -> Outcome {
    let upstream = await attempt(testCase, body)
    guard let erratum else { return upstream }
    if upstream == .pass {
      problems.append(
        "\(testCase.id) passes as upstream states it: upstream now agrees, delete the erratum")
      return .pass
    }
    do {
      guard let corrected = try adapter.corrected(testCase, by: erratum) else {
        return .skip(.other("upstream is wrong, and the correction cannot be stated"))
      }
      return await attempt(corrected, body)
    } catch {
      return .error("could not read the erratum's correction: \(error)")
    }
  }

  private func attempt(_ testCase: TestCase<Adapter.Input>, _ body: Body) async -> Outcome {
    do {
      return try await body(testCase)
    } catch {
      return .error("\(error)")
    }
  }
}
