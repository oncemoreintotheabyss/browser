import ConformanceRunner
import Testing

/// One of Infra's own data files in `Tests/Fixtures/infra/`, written to be proposed to
/// web-platform-tests, reported as a home-grown row until it is upstreamed.
enum HomeGrownRow {
  /// The row of the data file at `path`, such as `JSON/parse.json`.
  static func row(_ path: String) -> ReportRow {
    ReportRow(
      name: "Infra (home-grown)", area: .infra, suite: "infra", path: path, spec: "infra",
      isHomeGrown: true)
  }

  /// Each entry run through `outcome`, named by its operation, if the file has several, and
  /// its place in the list. An entry that throws is an error.
  static func results(
    _ entries: [[Any]], operation: String? = nil, outcome: ([Any]) throws -> Outcome
  ) -> [CaseResult] {
    entries.enumerated().map { index, entry in
      let id = [operation, String(index)].compactMap(\.self).joined(separator: " ")
      do {
        return CaseResult(id: id, outcome: try outcome(entry))
      } catch {
        return CaseResult(id: id, outcome: .error(String(describing: error)))
      }
    }
  }

  /// How one entry of an operation turns out.
  typealias Check = @Sendable ([Any]) throws -> Outcome

  /// Every entry of every operation in the file at `path`, which maps each operation's name to
  /// its entries, run through that operation's check. An operation with no check is an error,
  /// so that the row holds the whole file.
  static func results(ofOperationsIn path: String, checks: [String: Check]) throws
    -> [CaseResult]
  {
    try Fixtures.operations(path).flatMap { operation in
      guard let check = checks[operation] else {
        return [CaseResult(id: operation, outcome: .error("no check for \(operation)"))]
      }
      return results(
        try Fixtures.cases(path, operation: operation), operation: operation, outcome: check)
    }
  }

  /// Checks the file's results under the ratchet.
  static func check(_ path: String, _ results: [CaseResult]) throws {
    try Ratchet(row: row(path)).check(results)
  }
}
