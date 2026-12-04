/// One entry of a CSS `font-family` list.
public enum FontFamily: Sendable, Hashable {
  /// A family asked for by name, such as `Helvetica Neue`. Names are
  /// matched without regard to case.
  case named(String)

  /// A generic family keyword, such as `serif`.
  case generic(GenericFontFamily)
}
