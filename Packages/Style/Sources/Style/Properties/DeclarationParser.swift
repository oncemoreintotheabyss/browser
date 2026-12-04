import CSSParser
import StyleOutput

/// Turns a declaration `CSSParser` produced into the longhands it sets.
///
/// A declaration that is not valid produces nothing, so it is dropped as
/// CSS Syntax 3, section 8, and CSS Cascading and Inheritance 5, section 5,
/// ask: an unknown property, or a value that does not match the property's
/// grammar.
public enum DeclarationParser {
  /// The longhands `declaration` sets and their values; empty when the
  /// declaration is invalid. The `!important` flag is the caller's to keep.
  public static func parse(_ declaration: CSSDeclaration) -> [PropertyDeclaration] {
    if declaration.name.hasPrefix("--") {
      return [customProperty(declaration)]
    }
    let name = declaration.name.lowercased()
    if name == "all" {
      return all(declaration.value)
    }
    guard let definition = PropertyRegistry.definition(named: name) else { return [] }
    let values: [DeclaredValue]
    if let keyword = CSSWideKeyword(declaration.value) {
      values = Array(repeating: .cssWide(keyword), count: definition.longhands.count)
    } else if containsVariableReference(declaration.value) {
      let unparsed = UnparsedValue(declaredName: name, values: declaration.value)
      values = Array(repeating: .unparsed(unparsed), count: definition.longhands.count)
    } else {
      guard let parsed = parseValue(declaration.value, as: definition) else { return [] }
      values = parsed
    }
    return zip(definition.longhands, values).map(PropertyDeclaration.init)
  }

  /// Matches `values` against the grammar of `definition`, all of them.
  static func parseValue(_ values: [CSSComponentValue], as definition: PropertyDefinition)
    -> [DeclaredValue]?
  {
    var cursor = ValueCursor(values)
    guard let parsed = definition.parse(&cursor), cursor.isAtEnd else { return nil }
    return parsed
  }

  /// A custom property: any value, kept as written (CSS Variables 1,
  /// section 2). The name is case-sensitive.
  private static func customProperty(_ declaration: CSSDeclaration) -> PropertyDeclaration {
    let property = PropertyID.custom(declaration.name)
    if let keyword = CSSWideKeyword(declaration.value) {
      return PropertyDeclaration(property: property, value: .cssWide(keyword))
    }
    return PropertyDeclaration(property: property, value: .specified(.tokens(declaration.value)))
  }

  /// `all`: a CSS-wide keyword for every property but `direction`,
  /// `unicode-bidi`, and custom properties (CSS Cascading and Inheritance
  /// 5, section 3.2).
  private static func all(_ value: [CSSComponentValue]) -> [PropertyDeclaration] {
    guard let keyword = CSSWideKeyword(value) else { return [] }
    let properties =
      StyleProperty.allCases.filter { $0 != .direction }.map(PropertyID.physical) + [.content]
    return properties.map { PropertyDeclaration(property: $0, value: .cssWide(keyword)) }
  }

  /// Whether `var()` appears anywhere in the value, nested or not.
  static func containsVariableReference(_ values: [CSSComponentValue]) -> Bool {
    values.contains { value in
      switch value {
      case .block(let block): containsVariableReference(block.value)
      case .function(let function):
        function.name.lowercased() == "var" || containsVariableReference(function.value)
      case .token: false
      }
    }
  }
}
