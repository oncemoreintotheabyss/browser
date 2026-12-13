import ConformanceRunner

/// A web-platform-tests file whose subtests a package ports by hand, as ConformanceRunner's
/// cases: the ported outcomes, measured against what the file has upstream.
public struct WPTPortedFile {
  public var file: WPTTestFile

  public init(file: WPTTestFile) {
    self.file = file
  }

  /// The ported outcomes matched to upstream's subtests by name, a repeated name numbered as
  /// `WPTSubtestCases` numbers it. A subtest not ported is skipped for `reason`. A file in which
  /// no named subtest is found (a reftest, a page that registers its tests once its frames load,
  /// or one test named by the page's title) is its ported outcomes. `unknownNames` are the
  /// ported names upstream has no subtest for, which the caller should fail on.
  public func matched(
    _ outcomes: [(name: String, outcome: Outcome)], notPorted reason: SkipReason
  ) throws -> (results: [CaseResult], unknownNames: [String]) {
    let ported = Self.numbered(outcomes)
    let upstream = try WPTSubtestCases(file: file).cases().map(\.id)
    if upstream == [CaseID.oneLine(file.path)] || upstream == [""] {
      return (ported, [])
    }
    let byID = Dictionary(ported.map { ($0.id, $0.outcome) }) { first, _ in first }
    let results = upstream.map { id in CaseResult(id: id, outcome: byID[id] ?? .skip(reason)) }
    let upstreamIDs = Set(upstream)
    return (results, ported.map(\.id).filter { !upstreamIDs.contains($0) })
  }

  /// The ported cases under the IDs the package gave them, for a port whose names are not
  /// upstream's, followed by skips for `reason` (`not ported 1`, `not ported 2`, ...) up to the
  /// number of subtests the counter finds upstream, and at least one case in all.
  public func padded(_ ported: [CaseResult], notPorted reason: SkipReason) throws -> [CaseResult] {
    let upstreamCount = max(1, try WPTSubtestCounter().count(file).count)
    let missing = max(0, upstreamCount - ported.count)
    let skipped = (0..<missing).map { index in
      CaseResult(id: "not ported \(index + 1)", outcome: .skip(reason))
    }
    return ported + skipped
  }

  /// The outcomes in order, named by ID, a repeated name numbered as `WPTSubtestCases`
  /// numbers it.
  static func numbered(_ outcomes: [(name: String, outcome: Outcome)]) -> [CaseResult] {
    var seen: [String: Int] = [:]
    return outcomes.map { name, outcome in
      let id = CaseID.oneLine(name)
      seen[id, default: 0] += 1
      let count = seen[id, default: 1]
      return CaseResult(id: count == 1 ? id : "\(id) (\(count))", outcome: outcome)
    }
  }
}
