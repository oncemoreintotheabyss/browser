import CSSParser
import Infra

/// Specified values as CSSOM writes them for `element.style`
/// (https://drafts.csswg.org/cssom/#serialize-a-css-value), written from a declaration's
/// component values, for the values whose parsed form loses what CSSOM writes: a named color
/// is a color, a shadow's parts lose their order, a math function its calculation.
///
/// The font properties are written by `FontSpecifiedSerialization`, shadows by
/// `ShadowSpecifiedSerialization`. A longhand of one component and each side of a
/// shorthand of sides or of two values are written component by component: a color as
/// `SpecifiedComponent.color(_:)` writes it, a math function simplified, anything else as
/// `SpecifiedValueSerialization` writes its parsed value.
public enum ComponentSpecifiedSerialization {
  /// The serialized value of each longhand a declaration of `name` sets, in the order
  /// `DeclarationParser` gives them. Nil for a value that is not valid or holds a `var()`, a
  /// CSS-wide keyword, or a part this cannot write, for the caller to keep the text as written.
  public static func longhandValues(of name: String, value: [CSSComponentValue]) -> [String]? {
    guard CSSWideKeyword(value) == nil else { return nil }
    if let font = FontSpecifiedSerialization.longhandValues(of: name, value: value) {
      return font
    }
    guard let definition = PropertyRegistry.definition(named: name),
      DeclarationParser.parseValue(value, as: definition) != nil
    else { return nil }
    let components = value.filter { !$0.isWhitespace }
    if name == "background-position" {
      return BackgroundSpecifiedSerialization.axisValues(of: components)
    }
    if let whole = wholeValue(of: name, components) { return [whole] }
    switch name {
    case "background": return BackgroundSpecifiedShorthand.longhandValues(of: components)
    case "border-radius": return BorderRadiusSpecifiedSerialization.longhandValues(components)
    case "grid": return grid(components)
    case "grid-template": return parsedValues(of: name, components)
    case "text-decoration": return TextDecorationSpecifiedSerialization.longhandValues(components)
    case "vertical-align": return VerticalAlignSpecifiedSerialization.longhandValues(of: components)
    default: break
    }
    if let alignment = AlignmentSpecifiedSerialization.longhandValues(of: name, components) {
      return alignment
    }
    if let border = BorderSpecifiedSerialization.longhandValues(of: name, components) {
      return border
    }
    if let values = ListStyleSpecifiedSerialization.longhandValues(of: name, components)
      ?? OverflowClipMarginSerialization.longhandValues(of: name, components)
    {
      return values
    }
    if let names = ShorthandLonghandNames.sides(of: name) ?? ShorthandLonghandNames.pair(of: name) {
      return sideValues(names, components)
    }
    guard components.count == 1 else { return nil }
    return longhandComponent(components[0], of: name).map { [$0] }
  }

  /// A longhand whose value is a list, written whole.
  private static func wholeValue(of name: String, _ components: [CSSComponentValue]) -> String? {
    switch name {
    case "aspect-ratio": parsedValue(of: name, components)
    case "background-image": BackgroundImageSpecifiedSerialization.value(of: components)
    case "background-clip", "background-position-x", "background-position-y",
      "background-repeat", "background-size":
      BackgroundSpecifiedSerialization.value(of: name, components)
    case "border-spacing": TableProperties.spacing(of: components)
    case "box-shadow", "text-shadow": ShadowSpecifiedSerialization.value(of: components)
    case "color-scheme": colorScheme(components)
    case "content": ContentSpecifiedSerialization.value(of: components)
    case "grid-auto-flow": gridAutoFlow(components)
    case "grid-template-areas", "grid-template-columns", "grid-template-rows", "object-fit",
      "text-overflow":
      parsedValue(of: name, components)
    case "counter-increment":
      CounterSpecifiedSerialization.value(of: components, defaultValue: 1)
    case "counter-reset", "counter-set":
      CounterSpecifiedSerialization.value(of: components, defaultValue: 0)
    case "object-position": BackgroundSpecifiedSerialization.value(of: name, components)
    case "text-decoration-line": TextDecorationSpecifiedSerialization.line(components)
    case "text-indent": TextIndentProperty.specifiedValue(of: components)
    case "transform-origin", "-webkit-transform-origin":
      BackgroundSpecifiedSerialization.transformOrigin(of: components)
    default: nil
    }
  }

  /// `color-scheme`: its schemes as written, `light` and `dark` in lowercase, and `only` last,
  /// as browsers write it.
  private static func colorScheme(_ components: [CSSComponentValue]) -> String? {
    var schemes: [String] = []
    var isOnly = false
    for component in components {
      guard case .identifier(let name) = component.tokenKind else { return nil }
      let lowercased = name.asciiLowercased()
      if lowercased == "only" {
        isOnly = true
      } else {
        let isKeyword = ["dark", "light", "normal"].contains(lowercased)
        schemes.append(isKeyword ? lowercased : CSSSerialization.identifier(name))
      }
    }
    return (schemes + (isOnly ? ["only"] : [])).joined(separator: " ")
  }

  /// A longhand's value as `SpecifiedValueSerialization` writes it once parsed.
  private static func parsedValue(of name: String, _ components: [CSSComponentValue]) -> String? {
    guard let values = parsedValues(of: name, components), values.count == 1 else { return nil }
    return values[0]
  }

  /// `grid`'s longhands, `grid-auto-flow` written as `gridAutoFlow(_:)` writes it.
  private static func grid(_ components: [CSSComponentValue]) -> [String]? {
    guard var values = parsedValues(of: "grid", components) else { return nil }
    let flow = values[5]
    values[5] = GridSerialization.autoFlow(
      isColumn: flow.hasPrefix("column"), isDense: flow.hasSuffix("dense"))
    return values
  }

  /// Each longhand's value as `SpecifiedValueSerialization` writes it once parsed; nil when a
  /// math function in it would lose its `calc()`.
  private static func parsedValues(
    of name: String, _ components: [CSSComponentValue]
  ) -> [String]? {
    guard !MathFunctionSerialization.holdsOneValueCalculation(components),
      let definition = PropertyRegistry.definition(named: name),
      let parsed = DeclarationParser.parseValue(components, as: definition)
    else { return nil }
    let values = parsed.compactMap(SpecifiedValueSerialization.value(of:))
    return values.count == parsed.count ? values : nil
  }

  /// `grid-auto-flow`: the direction, then `dense`, with `row` left out beside `dense`, as
  /// browsers write it.
  private static func gridAutoFlow(_ components: [CSSComponentValue]) -> String? {
    let keywords = components.compactMap { component -> String? in
      guard case .identifier(let name) = component.tokenKind else { return nil }
      return name.asciiLowercased()
    }
    return GridSerialization.autoFlow(
      isColumn: keywords.contains("column"), isDense: keywords.contains("dense"))
  }

  /// Each side's value, from the components written: one for every side, or, for four sides,
  /// the right side copied to the left and the top to the bottom when they are left out.
  private static func sideValues(_ names: [String], _ components: [CSSComponentValue])
    -> [String]?
  {
    guard (1...names.count).contains(components.count) else { return nil }
    let indices: [Int] =
      switch (names.count, components.count) {
      case (4, 1), (2, 1): Array(repeating: 0, count: names.count)
      case (4, 2): [0, 1, 0, 1]
      case (4, 3): [0, 1, 2, 1]
      default: Array(0..<names.count)
      }
    var values: [String] = []
    for (name, index) in zip(names, indices) {
      guard let value = longhandComponent(components[index], of: name) else { return nil }
      values.append(value)
    }
    return values
  }

  /// One component as the whole value of the longhand `name`, or nil when it is not valid
  /// alone or has no serialization here.
  private static func longhandComponent(_ component: CSSComponentValue, of name: String)
    -> String?
  {
    if case .identifier(let keyword) = component.tokenKind,
      keyword.asciiLowercased() == "currentcolor"
    {
      return "currentcolor"
    }
    guard let definition = PropertyRegistry.definition(named: name),
      let parsed = DeclarationParser.parseValue([component], as: definition), parsed.count == 1
    else { return nil }
    if case .specified(.color) = parsed[0] { return SpecifiedComponent.color(component) }
    if case .function = component { return MathFunctionSerialization.specifiedValue(of: component) }
    return SpecifiedValueSerialization.value(of: parsed[0])
  }
}
