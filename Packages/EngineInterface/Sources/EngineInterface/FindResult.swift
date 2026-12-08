/// What a find in page found: how many matches, and which is current.
public struct FindResult: Equatable, Sendable {
  /// No matches, as for empty text.
  public static let none = FindResult(matchCount: 0, currentMatch: nil)

  public let matchCount: Int

  /// The current match's place among the matches, from 0, in document
  /// order; `nil` when there are none.
  public let currentMatch: Int?

  public init(matchCount: Int, currentMatch: Int?) {
    self.matchCount = matchCount
    self.currentMatch = currentMatch
  }

  /// The result of moving one match in `direction` from `current`, or of
  /// starting a new search when `current` is `nil`: the first match going
  /// forward, the last going backward. Wraps at either end, so every engine
  /// moves alike.
  public static func moving(from current: Int?, matchCount: Int, direction: FindDirection)
    -> FindResult
  {
    guard matchCount > 0 else { return .none }

    let step = direction == .forward ? 1 : -1
    let start = direction == .forward ? 0 : matchCount - 1
    let next = current.map { ($0 + step + matchCount) % matchCount } ?? start
    return FindResult(matchCount: matchCount, currentMatch: next)
  }
}
