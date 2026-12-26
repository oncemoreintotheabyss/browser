import StyleOutput

/// `-webkit-text-fill-color`: `<color>`, inherited, initial `currentcolor`,
/// [Compatibility](https://compat.spec.whatwg.org/#the-webkit-text-fill-color).
/// The color glyphs are filled with, in place of `color`.
enum TextFillColorProperty {
  static let definition = PropertyDefinition.longhand(.webkitTextFillColor, ValueGrammar.color)
}
