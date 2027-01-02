import Foundation

/// Specified values as CSS text, as CSSOM's "serialize a CSS value" writes them
/// (https://drafts.csswg.org/cssom/#serialize-a-css-value), for `element.style`.
///
/// Only the simple values have a serialization yet: a CSS-wide keyword, a keyword, a number,
/// an integer, and a length or percentage in one unit. Anything else is nil, for the caller
/// to keep the text it was written with.
public enum SpecifiedValueSerialization {
  /// A longhand's declared value as CSS text, or nil when it has no serialization here.
  public static func value(of value: DeclaredValue) -> String? {
    switch value {
    case .cssWide(let keyword): keyword.rawValue
    case .specified(let specified): self.value(of: specified)
    case .unparsed: nil
    }
  }

  /// A shorthand from its longhands' serialized values, by longhand name, as CSSOM's
  /// `getPropertyValue()` gives it: `background`, `border-radius`, `flex`, `flex-flow`, `font`,
  /// `font-variant`, `text-decoration`, `text-wrap`, `vertical-align`, `white-space`, the
  /// shorthands of four sides
  /// (`margin`, `padding`, `inset`, `border-width`, `border-style`, `border-color`), and those
  /// of two values (`gap`, `overflow`, `place-*`, `margin-block`, and the other flow-relative
  /// pairs). Nil for another shorthand, when a longhand is missing, or when the longhands mix a
  /// CSS-wide keyword with other values.
  public static func shorthandValue(of name: String, longhands: [String: String]) -> String? {
    guard let names = longhandNames(of: name) else { return nil }
    let values = names.compactMap { longhands[$0] }
    guard values.count == names.count, let first = values.first else { return nil }
    let wideKeywords = Set(CSSWideKeyword.allCases.map(\.rawValue))
    if values.contains(where: wideKeywords.contains) {
      return values.allSatisfy { $0 == first } ? first : nil
    }
    switch name {
    case "background": return BackgroundSpecifiedShorthand.shorthandValue(values)
    case "background-position":
      return BackgroundSpecifiedSerialization.shorthandPosition(
        horizontal: values[0], vertical: values[1])
    case "border-radius": return BorderRadiusSpecifiedSerialization.shorthandValue(values)
    case "flex": return values.joined(separator: " ")
    case "flex-flow": return flexFlow(direction: values[0], wrap: values[1])
    case "font":
      return FontShorthandSerialization.shorthandValue(
        longhands: Dictionary(uniqueKeysWithValues: zip(names, values)))
    case "font-variant": return fontVariant(values)
    case "grid-area", "grid-column", "grid-row":
      return GridLineSpecifiedSerialization.shorthandValue(values)
    case "grid": return GridShorthandSpecifiedSerialization.shorthandValue(values)
    case "grid-template": return GridTemplateSpecifiedSerialization.shorthandValue(values)
    case "overflow-clip-margin", "overflow-clip-margin-block", "overflow-clip-margin-inline":
      return OverflowClipMarginSerialization.shorthandValue(values)
    case "text-decoration":
      return TextDecorationSpecifiedSerialization.shorthandValue(
        line: values[0], thickness: values[1], style: values[2], color: values[3])
    case "text-wrap", "white-space":
      return TextShorthandSerialization.shorthandValue(of: name, keywords: values)
    case "vertical-align": return VerticalAlignSpecifiedSerialization.shorthandValue(values)
    default: break
    }
    if BorderSpecifiedSerialization.longhandNames(of: name) != nil {
      return BorderSpecifiedSerialization.shorthandValue(values)
    }
    if name == "list-style" { return ListStyleSpecifiedSerialization.shorthandValue(values) }
    if values.count == 4 { return BoxShorthandSerialization.shortestSides(values) }
    return values[0] == values[1] ? values[0] : values.joined(separator: " ")
  }

  /// Whether `shorthandValue(of:longhands:)` writes this shorthand.
  public static func writesShorthand(_ name: String) -> Bool {
    longhandNames(of: name) != nil
  }

  private static func longhandNames(of name: String) -> [String]? {
    switch name {
    case "background": BackgroundProperties.shorthandLonghands.map(\.rawValue)
    case "background-position": ["background-position-x", "background-position-y"]
    case "border-radius": BorderRadiusProperties.corners.map(\.rawValue)
    case "flex": ["flex-grow", "flex-shrink", "flex-basis"]
    case "flex-flow": ["flex-direction", "flex-wrap"]
    case "font": FontShorthand.longhands.map(\.rawValue)
    case "font-variant": FontVariantShorthand.longhands.map(\.rawValue)
    case "grid-area", "grid-column", "grid-row":
      GridLineSpecifiedSerialization.longhandNames(of: name)
    case "grid": GridShorthandSpecifiedSerialization.longhandNames
    case "grid-template": GridTemplateSpecifiedSerialization.longhandNames
    case "text-decoration":
      [
        "text-decoration-line", "text-decoration-thickness", "text-decoration-style",
        "text-decoration-color",
      ]
    case "text-wrap": ["text-wrap-mode", "text-wrap-style"]
    case "vertical-align": ["baseline-source", "alignment-baseline", "baseline-shift"]
    case "white-space": ["white-space-collapse", "text-wrap-mode", "white-space-trim"]
    default:
      ShorthandLonghandNames.sides(of: name) ?? ShorthandLonghandNames.pair(of: name)
        ?? BorderSpecifiedSerialization.longhandNames(of: name)
        ?? ListStyleSpecifiedSerialization.longhandNames(of: name)
        ?? OverflowClipMarginSerialization.longhandNames(of: name)
    }
  }

  /// `flex-flow` leaves out a longhand at its initial value, as browsers write it, and is
  /// `row` when both are.
  private static func flexFlow(direction: String, wrap: String) -> String {
    switch (direction, wrap) {
    case (_, "nowrap"): direction
    case ("row", _): wrap
    default: "\(direction) \(wrap)"
    }
  }

  /// `font-variant` writes the longhands that are not `normal`, in the grammar's order, and is
  /// `normal` when they all are. `none` stands for the ligatures alone, so the shorthand cannot
  /// write it beside another value: then it is empty.
  private static func fontVariant(_ values: [String]) -> String {
    let others = values.dropFirst().filter { $0 != "normal" }
    if values[0] == "none" { return others.isEmpty ? "none" : "" }
    let parts = values.filter { $0 != "normal" }
    return parts.isEmpty ? "normal" : parts.joined(separator: " ")
  }

  private static func value(of value: SpecifiedValue) -> String? {
    switch value {
    case .display(let display): display.keyword
    case .gridLine(let line): GridSerialization.line(line)
    case .gridTemplateAreas(let areas): GridSerialization.areas(areas)
    case .gridTrackList(let components): GridTrackListSpecifiedSerialization.value(components)
    case .gridTracks(let sizes): GridTrackListSpecifiedSerialization.value(sizes.map { .size($0) })
    case .integer(let integer): String(integer)
    case .keyword(let keyword): keyword
    case .keywords(let keywords): keywords.joined(separator: " ")
    case .length(let length): self.length(length)
    case .number(let number): self.number(number)
    case .textOverflow(let overflow): TextOverflowProperty.serialized(overflow)
    case .whiteSpaceTrim(let trim): TextShorthandSerialization.whiteSpaceTrim(trim)
    default: nil
    }
  }

  /// A length in one unit, or a percentage alone; a sum of them as `MathFunctionSerialization`
  /// writes its `calc()`; nil for a calculation, which is not kept.
  static func length(_ length: SpecifiedLength) -> String? {
    guard length.calculations.isEmpty else { return nil }
    switch (length.terms.count, length.percentage) {
    case (0, nil): return nil
    case (0, let percentage?): return number(percentage) + "%"
    case (1, nil): return number(length.terms[0].value) + length.terms[0].unit.rawValue
    case (_, let percentage):
      let units = length.terms.map { CalculationNode.length($0.value, $0.unit) }
      return MathFunctionSerialization.specifiedValue(
        ofSum: units + (percentage.map { [.percentage($0)] } ?? []))
    }
  }

  /// A number with up to six significant digits, an integer without a decimal point.
  static func number(_ value: Double) -> String {
    if value == value.rounded(), abs(value) < 1e15 { return String(Int(value)) }
    return String(format: "%.6g", value)
  }
}
