/// A successful match: where the pattern matched and what each group captured, as ranges of UTF-16
/// code unit indices into the input (what `d`'s match indices report).
public struct JSRegExpMatch: Sendable, Hashable {
  /// Element 0 is the whole match; element n is group n, or nil if it captured nothing.
  public var captures: [Range<Int>?]

  public init(captures: [Range<Int>?]) {
    self.captures = captures
  }

  /// The whole match.
  public var range: Range<Int> {
    captures[0] ?? 0..<0
  }
}
