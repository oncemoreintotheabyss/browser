/// What a row's outcomes say about its expected-failure list, and what else is wrong with them.
struct RatchetVerdict: Equatable {
  /// Cases that failed or errored without being listed.
  var unexpectedFailures: [String] = []
  /// Listed cases that passed, were skipped, or are not cases at all.
  var staleEntries: [String] = []
  /// Problems that no list change fixes: IDs used twice, skips without a reason in CI.
  var otherProblems: [String] = []
  /// Things to print but not to fail on: skips without a reason outside CI.
  var warnings: [String] = []

  init(results: [CaseResult], listed: Set<String>, isStrict: Bool) {
    var outcomes: [String: Outcome] = [:]
    for result in results {
      if outcomes.updateValue(result.outcome, forKey: result.id) != nil {
        otherProblems.append("Two cases have the ID \(result.id)")
      }
      if case .skip(let reason) = result.outcome, !reason.isGiven {
        let message = "Skipped without a reason: \(result.id)"
        if isStrict {
          otherProblems.append(message)
        } else {
          warnings.append(message)
        }
      }
      if result.outcome.isFailure, !listed.contains(result.id) {
        unexpectedFailures.append("Unexpected failure: \(result.id): \(result.outcome)")
      }
    }
    staleEntries = listed.sorted().compactMap { Self.staleness(of: $0, outcome: outcomes[$0]) }
  }

  /// Why a listed case should come off the list, or nil if it still fails.
  private static func staleness(of id: String, outcome: Outcome?) -> String? {
    switch outcome {
    case nil: "Listed as failing, and names no case: \(id)"
    case .pass: "Listed as failing, and passes: \(id)"
    case .skip: "Listed as failing, and not run: \(id)"
    case .error, .fail: nil
    }
  }

  /// What fails the test in each mode: recording rewrites the list, so only other problems
  /// remain; tightening drops the stale entries.
  func problems(in mode: RatchetEnvironment.Mode) -> [String] {
    switch mode {
    case .check: unexpectedFailures + staleEntries + otherProblems
    case .record: otherProblems
    case .tighten: unexpectedFailures + otherProblems
    }
  }
}
