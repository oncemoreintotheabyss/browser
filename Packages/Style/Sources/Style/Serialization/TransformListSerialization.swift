import CSSParser
import Infra

/// A `transform` value as a specified value: `none`, or each function by
/// its canonical name with its arguments separated by `", "`, a math
/// function written by `MathFunctionSerialization` and a number or
/// dimension as CSS writes numbers. `ROTATE(calc(45deg + 45deg))` is
/// `rotate(calc(90deg))`.
public enum TransformListSerialization {
  /// The serialization of `values`, a declaration's value, or nil when it
  /// is not a valid `transform`.
  public static func specifiedValue(of values: [CSSComponentValue]) -> String? {
    var cursor = ValueCursor(values)
    guard TransformFunctionGrammar.transformList(&cursor) != nil, cursor.isAtEnd else {
      return nil
    }
    let significant = values.filter { !$0.isWhitespace }
    var texts: [String] = []
    for value in significant {
      guard case .function(let function) = value else { return "none" }
      guard let text = self.function(function) else { return nil }
      texts.append(text)
    }
    return texts.joined(separator: " ")
  }

  private static let canonicalNames: [String: String] = [
    "matrix": "matrix",
    "rotate": "rotate",
    "scale": "scale",
    "scalex": "scaleX",
    "scaley": "scaleY",
    "skew": "skew",
    "skewx": "skewX",
    "skewy": "skewY",
    "translate": "translate",
    "translatex": "translateX",
    "translatey": "translateY",
  ]

  private static func function(_ function: CSSFunction) -> String? {
    guard let name = canonicalNames[function.name.asciiLowercased()] else { return nil }
    let significant = function.value.filter { !$0.isWhitespace }
    // The grammar has checked that arguments and commas alternate.
    var arguments: [String] = []
    for value in significant where value.tokenKind != .comma {
      guard let text = argument(value) else { return nil }
      arguments.append(text)
    }
    return "\(name)(\(arguments.joined(separator: ", ")))"
  }

  private static func argument(_ value: CSSComponentValue) -> String? {
    switch value.tokenKind {
    case .number(let number): ComputedValueSerialization.number(number.value)
    case .percentage(let number): ComputedValueSerialization.number(number.value) + "%"
    case .dimension(let number, let unit):
      ComputedValueSerialization.number(number.value) + unit.asciiLowercased()
    default: MathFunctionSerialization.specifiedValue(of: value)
    }
  }
}
