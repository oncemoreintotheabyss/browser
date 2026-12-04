/// How many times an atom repeats (22.2.2.5 CompileQuantifier).
public struct JSRegExpQuantifier: Sendable, Hashable {
  /// The fewest repetitions.
  public var minimum: Int

  /// The most repetitions, or nil for no limit. A count too large for `Int` is `Int.max`, which no
  /// input can reach.
  public var maximum: Int?

  /// False for a quantifier followed by `?`, which repeats as few times as it can.
  public var isGreedy: Bool

  public init(minimum: Int, maximum: Int?, isGreedy: Bool) {
    self.minimum = minimum
    self.maximum = maximum
    self.isGreedy = isGreedy
  }
}
