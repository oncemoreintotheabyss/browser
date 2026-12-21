/// A second try for the cases that failed without being on the expected-failure list, so that
/// a case that fails only under load (a timeout, a server slow to answer) does not fail the run.
///
/// A case that passes the second time passes, with a warning naming it as flaky; one that fails
/// again keeps its first outcome. A listed failure and an unexpected pass are never tried again.
struct UnexpectedFailureRetry {
  /// The cases the expected-failure list names.
  let listed: Set<String>

  /// The IDs of the cases that failed without being listed.
  func ids(in results: [CaseResult]) -> Set<String> {
    Set(results.filter { $0.outcome.isFailure && !listed.contains($0.id) }.map(\.id))
  }

  /// The first results, each case retried taking its second outcome where that passed, and
  /// the warnings that name those cases.
  func merged(_ first: [CaseResult], again: [String: Outcome]) -> (
    results: [CaseResult], warnings: [String]
  ) {
    let retried = ids(in: first)
    var warnings: [String] = []
    let results = first.map { result in
      guard retried.contains(result.id), again[result.id] == .pass else { return result }
      warnings.append("Flaky: \(result.id) failed (\(result.outcome)), then passed when run again")
      var passed = result
      passed.outcome = .pass
      return passed
    }
    return (results, warnings)
  }

  /// The outcomes of a run made again, by case ID; the first, where an ID comes twice.
  static func outcomes(_ results: [CaseResult]) -> [String: Outcome] {
    Dictionary(results.map { ($0.id, $0.outcome) }) { first, _ in first }
  }
}
