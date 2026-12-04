/// A backreference: `\` DecimalEscape or `\k` GroupName (22.2.2.7 BackreferenceMatcher).
public enum JSRegExpBackreference: Sendable, Hashable {
  /// `\n`: the group numbered `n`.
  case numbered(Int)

  /// `\k<name>`: every group with that name. Several groups may share a name when no two can both
  /// participate in a match; `JSRegExpPattern.groupIndices(named:)` lists them.
  case named(String)
}
