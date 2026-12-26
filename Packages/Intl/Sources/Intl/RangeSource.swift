/// Which end of a range a piece writes, or both, each raw value the
/// `source` that `formatRangeToParts` writes.
public enum RangeSource: String, Hashable, Sendable {
  case endRange
  case shared
  case startRange
}
