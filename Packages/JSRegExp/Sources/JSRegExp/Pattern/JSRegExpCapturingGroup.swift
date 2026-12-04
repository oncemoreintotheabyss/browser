/// `( Disjunction )` or `(?<name> Disjunction )` (22.2.2.7 CompileAtom).
public struct JSRegExpCapturingGroup: Sendable, Hashable {
  /// The group's number, from 1, in the order of opening parentheses (CountLeftCapturingParensBefore
  /// plus one).
  public var index: Int

  /// The GroupName, if any (CapturingGroupName).
  public var name: String?

  /// What the group matches.
  public var body: JSRegExpNode

  public init(index: Int, name: String?, body: JSRegExpNode) {
    self.index = index
    self.name = name
    self.body = body
  }
}
