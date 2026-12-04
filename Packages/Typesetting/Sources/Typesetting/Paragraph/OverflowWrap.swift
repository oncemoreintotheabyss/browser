/// The CSS `overflow-wrap` of a paragraph: what happens to a word that is
/// wider than the line.
public enum OverflowWrap: Sendable, Hashable {
  /// The word may break at any character to stay on the line, and those
  /// break points count when the paragraph's min-content width is
  /// measured.
  case anywhere

  /// The word may break at any character to stay on the line, but only
  /// when there is no other place to break; the min-content width is
  /// measured as if it could not.
  case breakWord

  /// The word overflows the line.
  case normal
}
