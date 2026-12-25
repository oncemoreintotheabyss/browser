import CSSParser
import Infra

/// One component value of a valid declaration as CSSOM writes it in a specified value.
enum SpecifiedComponent {
  /// A `<color>`: a keyword (a named color, `currentcolor`, `transparent`, a system color) in
  /// lowercase, anything else as `ColorSerialization` writes its declared value; nil for a
  /// color known only when computed, such as `light-dark()`.
  static func color(_ component: CSSComponentValue) -> String? {
    if case .identifier(let keyword) = component.tokenKind { return keyword.asciiLowercased() }
    return ColorSerialization.serialization(of: component)
  }

  /// A `<length>` or `<length-percentage>`: a zero without a unit is `0px`, a math function
  /// simplified; nil for anything else.
  static func length(_ component: CSSComponentValue) -> String? {
    if case .function = component { return MathFunctionSerialization.specifiedValue(of: component) }
    let number = SpecifiedValueSerialization.number
    switch component.tokenKind {
    case .number(let value) where value.value == 0: return "0px"
    case .percentage(let value): return number(value.value) + "%"
    case .dimension(let value, let unit): return number(value.value) + unit.asciiLowercased()
    default: return nil
    }
  }

  /// Whether `component` is a `<length>`, a `<percentage>`, a zero, or a math function.
  static func isLength(_ component: CSSComponentValue) -> Bool {
    switch component.tokenKind {
    case .dimension, .percentage: true
    case .number(let value): value.value == 0
    default:
      if case .function(let function) = component {
        CalculationParser.isMathFunction(function.name)
      } else {
        false
      }
    }
  }
}
