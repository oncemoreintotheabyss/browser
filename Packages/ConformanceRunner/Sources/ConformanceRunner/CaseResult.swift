/// A case's stable ID, how it ended, and its standing when it differs from the row's spec.
public struct CaseResult: Equatable, Sendable {
  public var id: String
  public var outcome: Outcome
  public var standing: CaseStanding?

  public init(id: String, outcome: Outcome, standing: CaseStanding? = nil) {
    self.id = id
    self.outcome = outcome
    self.standing = standing
  }
}
