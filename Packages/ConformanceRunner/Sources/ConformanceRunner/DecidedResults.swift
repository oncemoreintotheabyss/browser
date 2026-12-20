/// A row's results with its support decisions applied: each case decided against is a skip with
/// its decision, whatever it did, and each decision that names no case is a problem.
struct DecidedResults {
  var results: [CaseResult]
  var problems: [String] = []

  init(_ results: [CaseResult], decisions: [SupportDecision]) {
    let notSupported = Self.notSupported(decisions)
    self.results = results.map { result in
      guard let decision = notSupported[result.id] else { return result }
      var decided = result
      decided.outcome = .skip(.notSupported(decision: decision))
      return decided
    }
    let ids = Set(results.map(\.id))
    for decision in decisions where !ids.contains(decision.id) {
      problems.append("A support decision names no case: \(decision.id)")
    }
  }

  /// Each case decided against, with where it was decided.
  static func notSupported(_ decisions: [SupportDecision]) -> [String: String] {
    Dictionary(
      decisions.filter { !$0.isSupported }.map { ($0.id, $0.decision) }
    ) { first, _ in first }
  }
}
