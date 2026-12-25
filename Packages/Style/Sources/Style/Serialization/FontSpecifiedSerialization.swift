import CSSParser

/// The specified values of the font properties as CSSOM writes them for `element.style`
/// (https://drafts.csswg.org/cssom/#serialize-a-css-value): each part as it was written,
/// canonicalized, since the parsed values lose what was written (`bold` is a weight of 700,
/// `condensed` a width of 75%, a math function its result).
///
/// Keywords are in lowercase, numbers as `SpecifiedValueSerialization` writes them, and a math
/// function by `MathFunctionSerialization`. `font-family` writes each family as computed values
/// do (`FontFamilySerialization`), a generic family as its keyword; `font-feature-settings` is
/// in its canonical form, a value of 1 left out.
public enum FontSpecifiedSerialization {
  /// The serialized value of each longhand a declaration of `name` sets, in the order
  /// `DeclarationParser` gives them, for `font` (the longhands it only resets as `normal`) and
  /// the font longhands. Nil for another property, a value that is not valid or holds a
  /// `var()`, a CSS-wide keyword, a system font name, or a part this cannot write.
  public static func longhandValues(of name: String, value: [CSSComponentValue]) -> [String]? {
    guard CSSWideKeyword(value) == nil else { return nil }
    if name == "font" { return fontLonghands(value) }
    guard let definition = PropertyRegistry.definition(named: name),
      DeclarationParser.parseValue(value, as: definition) != nil
    else { return nil }
    let components = value.filter { !$0.isWhitespace }[...]
    return longhandValue(of: name, components).map { [$0] }
  }

  private static func longhandValue(
    of name: String, _ components: ArraySlice<CSSComponentValue>
  ) -> String? {
    switch name {
    case "font-family": family(components)
    case "font-feature-settings": featureSettings(components)
    case "font-size", "font-stretch", "font-weight", "font-width", "line-height":
      components.count == 1 ? self.component(components[components.startIndex]) : nil
    case "font-style": style(components)
    default: nil
    }
  }

  /// The longhands of `font`, in `FontShorthand.longhands` order: the ones the value leaves
  /// out at their initial values, which are all `normal` but the size and family it requires.
  private static func fontLonghands(_ value: [CSSComponentValue]) -> [String]? {
    var cursor = ValueCursor(value)
    guard let parts = FontShorthandParts.parse(&cursor) else { return nil }
    let named: [(String, FontShorthandParts.Part?)] = [
      ("font-style", parts.style), ("font-variant-caps", parts.variant),
      ("font-weight", parts.weight), ("font-width", parts.width), ("font-size", parts.size),
      ("line-height", parts.lineHeight), ("font-family", parts.family),
    ]
    var values: [String] = []
    for (name, part) in named {
      guard let part else {
        values.append("normal")
        continue
      }
      let text =
        name == "font-variant-caps" ? "small-caps" : longhandValue(of: name, part.components)
      guard let text else { return nil }
      values.append(text)
    }
    return values + Array(repeating: "normal", count: 5)
  }

  /// `normal`, `italic`, or `oblique` with its angle as written; `oblique` with an angle of
  /// zero written as a dimension is `normal`, as engines write it.
  private static func style(_ components: ArraySlice<CSSComponentValue>) -> String? {
    guard let keyword = components.first.flatMap(component) else { return nil }
    guard components.count == 2, let angle = components.last else { return keyword }
    if case .dimension(let number, _) = angle.tokenKind, number.value == 0 { return "normal" }
    return self.component(angle).map { "\(keyword) \($0)" }
  }

  /// Each family by `FontFamilySerialization`, a generic family (even one `StyleOutput` has no
  /// case for) as its keyword; nil for `generic()`.
  private static func family(_ components: ArraySlice<CSSComponentValue>) -> String? {
    var families: [String] = []
    for item in components.split(whereSeparator: { $0.tokenKind == .comma }) {
      guard let family = familyItem(item) else { return nil }
      families.append(family)
    }
    return families.joined(separator: ", ")
  }

  private static func familyItem(_ item: ArraySlice<CSSComponentValue>) -> String? {
    if item.count == 1, case .string(let name) = item.first?.tokenKind {
      return FontFamilySerialization.family(.named(name))
    }
    var words: [String] = []
    for component in item {
      guard case .identifier(let word) = component.tokenKind else { return nil }
      words.append(word)
    }
    if words.count == 1, FontProperties.isReservedInFamilyName(words[0]) {
      return words[0].lowercased()
    }
    return FontFamilySerialization.family(.named(words.joined(separator: " ")))
  }

  /// The settings as computed values write them, when every value is written without a math
  /// function.
  private static func featureSettings(_ components: ArraySlice<CSSComponentValue>) -> String? {
    guard components.allSatisfy({ if case .token = $0 { true } else { false } }),
      let definition = PropertyRegistry.definition(named: "font-feature-settings"),
      case .specified(.fontFeatureSettings(let settings))? =
        DeclarationParser.parseValue(Array(components), as: definition)?.first
    else { return nil }
    return KeywordSerialization.featureSettings(settings)
  }

  /// A keyword, number, percentage, or dimension token, or a math function.
  private static func component(_ value: CSSComponentValue) -> String? {
    if case .function = value { return MathFunctionSerialization.specifiedValue(of: value) }
    let number = SpecifiedValueSerialization.number
    switch value.tokenKind {
    case .identifier(let keyword): return keyword.lowercased()
    case .number(let value): return number(value.value)
    case .percentage(let value): return number(value.value) + "%"
    case .dimension(let value, let unit): return number(value.value) + unit.lowercased()
    default: return nil
    }
  }
}
