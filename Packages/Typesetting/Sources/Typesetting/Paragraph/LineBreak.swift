/// The CSS `line-break` of a paragraph: how strict the line breaking rules
/// are.
public enum LineBreak: Sendable, Hashable {
  /// A line may break between any two characters, punctuation included.
  case anywhere

  /// The user agent's choice, which here is ``normal``.
  case auto

  /// The least strict rules. The same as ``normal`` for now.
  case loose

  /// The usual rules: a line may start with a small kana or a prolonged
  /// sound mark.
  case normal

  /// The strictest rules: a line may not start with a small kana or a
  /// prolonged sound mark.
  case strict
}
