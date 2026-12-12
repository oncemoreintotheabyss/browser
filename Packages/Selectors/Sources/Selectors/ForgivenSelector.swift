/// An invalid item of a forgiving selector list, as written: `:unknown` in
/// `:is(a, :unknown)`. Selectors Level 4, section 16.1, drops it; wpt and
/// browsers keep its text, so that `:is(a, :unknown)` serializes as it was
/// written. It matches nothing.
public struct ForgivenSelector: Sendable, Hashable {
  /// The item's source text without the whitespace around it. Empty for
  /// the empty item between two commas.
  public var text: String

  /// Where the item was in its list: how many items, valid or forgiven,
  /// came before it.
  public var position: Int

  public init(text: String, position: Int) {
    self.text = text
    self.position = position
  }
}
