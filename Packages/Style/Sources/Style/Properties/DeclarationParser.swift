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
      // `--` alone is reserved, not a custom property name (CSS Variables 1, section 2).
      return declaration.name == "--" ? [] : [customProperty(declaration)]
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
      guard !hasPartlyWrappedFallback(declaration.value) else { return [] }
      values = definition.longhands.map {
        .unparsed(UnparsedValue(declaredName: name, longhand: $0, values: declaration.value))
      }
    } else if let parsed = parseValue(declaration.value, as: definition) {
      values = parsed
    } else {
      // A value that needs the element, `currentcolor` inside a color
      // function, a system color or `light-dark()` (its color scheme), or
      // a number from a relative length (`calc(1em / 1px)`), is parsed
      // again when computed; it must parse now with any color, scheme,
      // and lengths in their place.
      guard parsesForSomeElement(declaration.value, as: definition) else { return [] }
      values = definition.longhands.map {
        .unparsed(UnparsedValue(declaredName: name, longhand: $0, values: declaration.value))
      }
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
      StyleProperty.allCases.filter { $0 != .direction }.map(PropertyID.physical)
      + [.content] + PropertyRegistry.uncarriedLonghands
    return properties.map { PropertyDeclaration(property: $0, value: .cssWide(keyword)) }
  }

  /// Whether `values` parse once `currentcolor`, the used color scheme,
  /// the relative lengths, and the element's place among its siblings are
  /// known.
  private static func parsesForSomeElement(
    _ values: [CSSComponentValue], as definition: PropertyDefinition
  ) -> Bool {
    let parsed = ColorParser.$currentColor.withValue(.black) {
      ColorParser.$colorScheme.withValue(.light) {
        CalculationEvaluator.$relativeLengths.withValue(.placeholder) {
          TreeCounting.$current.withValue(.placeholder) {
            parseValue(values, as: definition)
          }
        }
      }
    }
    return parsed != nil
  }

  /// Whether `var()` appears anywhere in the value, nested or not.
  /// Whether a `var()` in `values` has a fallback with a `{}`-block beside other values, which
  /// makes the declaration invalid: a fallback may be `{}`-wrapped only whole (CSS Values 5,
  /// section 8.2).
  static func hasPartlyWrappedFallback(_ values: [CSSComponentValue]) -> Bool {
    values.contains { value in
      switch value {
      case .block(let block): hasPartlyWrappedFallback(block.value)
      case .function(let function):
        isPartlyWrapped(function) || hasPartlyWrappedFallback(function.value)
      case .token: false
      }
    }
  }

  private static func isPartlyWrapped(_ function: CSSFunction) -> Bool {
    guard function.name.lowercased() == "var",
      let comma = function.value.firstIndex(where: { $0.tokenKind == .comma })
    else { return false }
    let fallback = function.value[(comma + 1)...].filter { !$0.isWhitespace }
    let hasBraces = fallback.contains {
      if case .block(let block) = $0, block.kind == .curlyBracket { true } else { false }
    }
    return hasBraces && fallback.count > 1
  }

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
