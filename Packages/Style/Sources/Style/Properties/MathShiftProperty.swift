/// `math-shift`: `normal | compact`, initially `normal`, inherited; how
/// high superscripts are shifted:
/// [MathML Core](https://w3c.github.io/mathml-core/#propdef-math-shift).
/// Nothing lays out math yet, and `StyleOutput` does not carry it.
enum MathShiftProperty {
  static let property = UncarriedProperty(name: "math-shift", isInherited: true)

  static let definition = PropertyDefinition.uncarried(property) { cursor in
    ValueGrammar.keyword(&cursor, ["compact", "normal"])
  }
}
