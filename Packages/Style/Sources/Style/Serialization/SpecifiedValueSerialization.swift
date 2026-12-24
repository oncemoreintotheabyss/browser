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
  /// `getPropertyValue()` gives it: `flex` and `flex-flow`. Nil for another shorthand, when
  /// a longhand is missing, or when the longhands mix a CSS-wide keyword with other values.
  public static func shorthandValue(of name: String, longhands: [String: String]) -> String? {
    let names: [String]
    switch name {
    case "flex": names = ["flex-grow", "flex-shrink", "flex-basis"]
    case "flex-flow": names = ["flex-direction", "flex-wrap"]
    default: return nil
    }
    let values = names.compactMap { longhands[$0] }
    guard values.count == names.count, let first = values.first else { return nil }
    let wideKeywords = Set(CSSWideKeyword.allCases.map(\.rawValue))
    if values.contains(where: wideKeywords.contains) {
      return values.allSatisfy { $0 == first } ? first : nil
    }
    guard name == "flex-flow" else { return values.joined(separator: " ") }
    return flexFlow(direction: values[0], wrap: values[1])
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

  private static func value(of value: SpecifiedValue) -> String? {
    switch value {
    case .integer(let integer): String(integer)
    case .keyword(let keyword): keyword
    case .length(let length): self.length(length)
    case .number(let number): self.number(number)
    default: nil
    }
  }

  /// A length in one unit, or a percentage alone; nil for a sum or a calculation, whose
  /// `calc()` is not kept.
  private static func length(_ length: SpecifiedLength) -> String? {
    guard length.calculations.isEmpty else { return nil }
    switch (length.terms.count, length.percentage) {
    case (0, let percentage?): return number(percentage) + "%"
    case (1, nil): return number(length.terms[0].value) + length.terms[0].unit.rawValue
    default: return nil
    }
  }

  /// A number with up to six significant digits, an integer without a decimal point.
  static func number(_ value: Double) -> String {
    if value == value.rounded(), abs(value) < 1e15 { return String(Int(value)) }
    return String(format: "%.6g", value)
  }
}
