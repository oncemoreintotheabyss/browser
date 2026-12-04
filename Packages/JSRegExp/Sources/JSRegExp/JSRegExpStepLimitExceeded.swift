/// A match was stopped because it ran more steps than the embedder allowed.
///
/// A backtracking matcher can take exponential time on some patterns (`/(a*)*b/` against a long
/// run of `a`), and the specification sets no limit. The embedder chooses one per match and decides
/// what a script sees when it is reached.
public struct JSRegExpStepLimitExceeded: Error, Sendable, Hashable {
  /// The limit that was reached.
  public var stepLimit: Int

  public init(stepLimit: Int) {
    self.stepLimit = stepLimit
  }
}
