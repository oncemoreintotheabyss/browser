/// CSS `tab-size`: how far apart the tab stops a preserved tab advances to
/// are.
public enum TabSize: Sendable, Hashable {
  /// A length in CSS pixels.
  case length(Double)

  /// A number of spaces: that many times the advance of U+0020 SPACE in
  /// the tab's font, with its letter and word spacing.
  case spaces(Double)
}
