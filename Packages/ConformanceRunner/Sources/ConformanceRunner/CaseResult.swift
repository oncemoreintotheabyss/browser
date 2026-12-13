/// A case's stable ID and how it ended.
public struct CaseResult: Equatable, Sendable {
  public var id: String
  public var outcome: Outcome

  public init(id: String, outcome: Outcome) {
    self.id = id
    self.outcome = outcome
  }
}
