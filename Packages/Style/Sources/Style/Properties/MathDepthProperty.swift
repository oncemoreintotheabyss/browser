import CSSParser

/// `math-depth`: `auto-add | add(<integer>) | <integer>`, initially 0,
/// inherited; the nesting depth that scales math's font size:
/// [MathML Core](https://w3c.github.io/mathml-core/#propdef-math-depth).
/// Nothing lays out math yet, and `StyleOutput` does not carry it.
enum MathDepthProperty {
  static let property = UncarriedProperty(name: "math-depth", isInherited: true)

  static let definition = PropertyDefinition.uncarried(property) { cursor in
    if cursor.consumeKeyword("auto-add") { return .keyword("auto-add") }
    if let addition = cursor.attempt(addition) { return .mathDepthAddition(addition) }
    return cursor.consumeInteger().map(SpecifiedValue.integer)
  }

  /// `add(<integer>)`: the parent's depth plus the integer.
  private static func addition(_ cursor: inout ValueCursor) -> Int? {
    guard case .function(let function) = cursor.consume(), function.name.lowercased() == "add"
    else { return nil }
    var arguments = ValueCursor(function.value)
    guard let integer = arguments.consumeInteger(), arguments.isAtEnd else { return nil }
    return integer
  }
}
