/// The counts of a row's outcomes.
struct Tally: Equatable {
  var passing = 0
  var failing = 0
  var errors = 0
  var skipped = 0
  /// How many cases each reason skipped, by the reason's text.
  var skipReasons: [String: Int] = [:]

  init(_ results: [CaseResult]) {
    for result in results {
      count(result.outcome)
    }
  }

  /// The cases that ran: the report's total.
  var total: Int { passing + failing + errors }

  private mutating func count(_ outcome: Outcome) {
    switch outcome {
    case .error: errors += 1
    case .fail: failing += 1
    case .pass: passing += 1
    case .skip(let reason):
      skipped += 1
      skipReasons[reason.description, default: 0] += 1
    }
  }
}
