/// `math-style`: `normal | compact`, initially `normal`, inherited; whether
/// math is laid out to minimize its logical height:
/// [MathML Core](https://w3c.github.io/mathml-core/#propdef-math-style).
/// Nothing lays out math yet, and `StyleOutput` does not carry it.
enum MathStyleProperty {
  static let property = UncarriedProperty(name: "math-style", isInherited: true)

  static let definition = PropertyDefinition.uncarried(property) { cursor in
    ValueGrammar.keyword(&cursor, ["compact", "normal"])
  }
}
