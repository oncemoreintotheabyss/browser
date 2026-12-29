import StyleOutput

/// `math-style`: `normal | compact`, initially `normal`, inherited; whether
/// math is laid out to minimize its logical height:
/// [MathML Core](https://w3c.github.io/mathml-core/#propdef-math-style).
/// Nothing lays out math yet.
enum MathStyleProperty {
  static let definition = PropertyDefinition.keyword(
    .mathStyle, ValueGrammar.keywords(of: MathStyle.self))
}
