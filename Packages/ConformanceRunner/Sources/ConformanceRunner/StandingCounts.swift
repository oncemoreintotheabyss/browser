/// The counts of a row's cases of one standing, as the record gives them: they are also in the
/// row's own counts, so the report can take them out.
struct StandingCounts: Codable, Equatable {
  var passing = 0
  /// The cases run: passing, failing, and errors.
  var total = 0
  /// The cases run and the cases skipped.
  var upstreamTotal = 0

  mutating func count(_ outcome: Outcome) {
    upstreamTotal += 1
    if outcome.isRun { total += 1 }
    if outcome == .pass { passing += 1 }
  }
}
