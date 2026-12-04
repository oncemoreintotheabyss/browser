/// The CSS `word-break` of a paragraph: whether a line may break inside a
/// word.
public enum WordBreak: Sendable, Hashable {
  /// A line may break between any two letters, as it may between two
  /// ideographs.
  case breakAll

  /// A line may not break between two ideographs or Korean syllables
  /// either: only at spaces and punctuation.
  case keepAll

  /// Words break where their script's customs say.
  case normal
}
