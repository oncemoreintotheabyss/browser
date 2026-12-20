/// What a package chose for one upstream test: not to support what it tests, so it is not run
/// and is reported as a skip with the decision, or to support it ahead of its standard, so it
/// runs as any other case and the decision is on record. "Not yet" is the default and needs no
/// entry.
public struct SupportDecision: Decodable, Equatable, Sendable {
  /// The case's ID, as the adapter gives it.
  public var id: String
  /// Whether the package supports what the case tests.
  public var isSupported: Bool
  /// Where it was decided: an issue, or a file in the package's `decisions/`.
  public var decision: String

  public init(id: String, isSupported: Bool, decision: String) {
    self.id = id
    self.isSupported = isSupported
    self.decision = decision
  }

  private enum CodingKeys: String, CodingKey {
    case decision
    case id
    case isSupported = "supported"
  }
}
