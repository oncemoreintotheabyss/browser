extension Article {
  /// The writing direction of an article: the states of HTML's `dir` attribute.
  ///
  /// https://html.spec.whatwg.org/multipage/dom.html#the-dir-attribute
  public enum Direction: String, Hashable, Sendable {
    /// The text itself decides.
    case auto
    case leftToRight = "ltr"
    case rightToLeft = "rtl"
  }
}
