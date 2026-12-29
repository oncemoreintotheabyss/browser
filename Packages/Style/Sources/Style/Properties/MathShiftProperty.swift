import StyleOutput

/// `math-shift`: `normal | compact`, initially `normal`, inherited; how
/// high superscripts are shifted:
/// [MathML Core](https://w3c.github.io/mathml-core/#propdef-math-shift).
/// Nothing lays out math yet.
enum MathShiftProperty {
  static let definition = PropertyDefinition.keyword(
    .mathShift, ValueGrammar.keywords(of: MathShift.self))
}
