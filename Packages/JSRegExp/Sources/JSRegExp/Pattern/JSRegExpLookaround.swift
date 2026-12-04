/// Which of the four lookaround assertions a group is (22.2.2.4).
public enum JSRegExpLookaround: Sendable, Hashable {
  /// `(?= ... )`
  case lookahead
  /// `(?! ... )`
  case negativeLookahead
  /// `(?<= ... )`, matched right to left.
  case lookbehind
  /// `(?<! ... )`, matched right to left.
  case negativeLookbehind

  /// Whether the body is matched backward, from the current position to the left.
  public var isBackward: Bool { self == .lookbehind || self == .negativeLookbehind }

  /// Whether the assertion succeeds when its body does not match.
  public var isNegative: Bool { self == .negativeLookahead || self == .negativeLookbehind }
}
