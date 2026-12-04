/// The CSS `white-space` of a paragraph, as far as line breaking is
/// concerned: whether lines wrap, and whether spaces at the end of a line
/// hang.
///
/// Collapsing runs of white space is not done here: the text a
/// ``Paragraph`` holds is taken as already collapsed where its
/// `white-space` says to. A line feed that is still in the text always
/// ends a line, in every mode, which is also how to write a `<br>`.
public enum WhiteSpace: Sendable, Hashable {
  /// Lines wrap. Spaces at the end of a wrapped line hang.
  case normal

  /// Lines break only at line feeds.
  case nowrap

  /// Lines break only at line feeds, and spaces at the end of a line count
  /// toward its width.
  case pre

  /// Lines wrap. Spaces at the end of a line hang.
  case preLine

  /// Lines wrap. Spaces at the end of a line hang.
  case preWrap

  /// Whether a line may break anywhere but at a forced break.
  var wraps: Bool {
    switch self {
    case .normal, .preLine, .preWrap: true
    case .nowrap, .pre: false
    }
  }

  /// Whether spaces at the end of a line are left out of its width.
  var hangsTrailingSpaces: Bool {
    self != .pre
  }
}
