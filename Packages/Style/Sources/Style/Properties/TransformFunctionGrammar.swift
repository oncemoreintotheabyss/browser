import CSSParser
import Infra
import StyleOutput

/// `<transform-list>` and the 2D transform functions of CSS Transforms 1,
/// section 9, with `scale()`, `scaleX()`, and `scaleY()` taking a
/// percentage too (CSS Transforms 2, section 6). The 3D functions are not
/// parsed yet, so a list with one is invalid.
enum TransformFunctionGrammar {
  /// `none | <transform-function>+`, as functions in order, empty for
  /// `none`.
  static func transformList(_ cursor: inout ValueCursor) -> [SpecifiedTransformFunction]? {
    if cursor.consumeKeyword("none") { return [] }
    var functions: [SpecifiedTransformFunction] = []
    while case .function(let function) = cursor.next {
      guard let parsed = transformFunction(function) else { return nil }
      functions.append(parsed)
      _ = cursor.consume()
    }
    return functions.isEmpty ? nil : functions
  }

  /// One transform function, with its arguments separated by commas.
  static func transformFunction(_ function: CSSFunction) -> SpecifiedTransformFunction? {
    var arguments = ValueCursor(function.value)
    let parsed: SpecifiedTransformFunction?
    switch function.name.asciiLowercased() {
    case "matrix": parsed = matrix(&arguments)
    case "rotate": parsed = angle(&arguments).map { .rotate(degrees: $0) }
    case "scale": parsed = scale(&arguments)
    case "scalex": parsed = factor(&arguments).map { .scale(horizontal: $0, vertical: 1) }
    case "scaley": parsed = factor(&arguments).map { .scale(horizontal: 1, vertical: $0) }
    case "skew": parsed = skew(&arguments)
    case "skewx": parsed = angle(&arguments).map { .skew(horizontal: $0, vertical: 0) }
    case "skewy": parsed = angle(&arguments).map { .skew(horizontal: 0, vertical: $0) }
    case "translate": parsed = translate(&arguments)
    case "translatex":
      parsed = length(&arguments).map { .translate(horizontal: $0, vertical: .zero) }
    case "translatey":
      parsed = length(&arguments).map { .translate(horizontal: .zero, vertical: $0) }
    default: parsed = nil
    }
    return arguments.isAtEnd ? parsed : nil
  }

  /// `matrix( <number>#{6} )`.
  private static func matrix(_ cursor: inout ValueCursor) -> SpecifiedTransformFunction? {
    var numbers: [Double] = []
    while numbers.count < 6, let number = cursor.consumeNumber() {
      numbers.append(number)
      if numbers.count < 6, !cursor.consumeComma() { return nil }
    }
    guard numbers.count == 6 else { return nil }
    return .matrix(
      TransformMatrix(
        m11: numbers[0], m12: numbers[1], m21: numbers[2], m22: numbers[3], m41: numbers[4],
        m42: numbers[5]))
  }

  /// `scale( [ <number> | <percentage> ]#{1,2} )`: one factor scales both
  /// axes.
  private static func scale(_ cursor: inout ValueCursor) -> SpecifiedTransformFunction? {
    guard let horizontal = factor(&cursor) else { return nil }
    guard cursor.consumeComma() else { return .scale(horizontal: horizontal, vertical: horizontal) }
    return factor(&cursor).map { .scale(horizontal: horizontal, vertical: $0) }
  }

  /// `skew( [ <angle> | <zero> ] , [ <angle> | <zero> ]? )`.
  private static func skew(_ cursor: inout ValueCursor) -> SpecifiedTransformFunction? {
    guard let horizontal = angle(&cursor) else { return nil }
    guard cursor.consumeComma() else { return .skew(horizontal: horizontal, vertical: 0) }
    return angle(&cursor).map { .skew(horizontal: horizontal, vertical: $0) }
  }

  /// `translate( <length-percentage> , <length-percentage>? )`.
  private static func translate(_ cursor: inout ValueCursor) -> SpecifiedTransformFunction? {
    guard let horizontal = length(&cursor) else { return nil }
    guard cursor.consumeComma() else { return .translate(horizontal: horizontal, vertical: .zero) }
    return length(&cursor).map { .translate(horizontal: horizontal, vertical: $0) }
  }

  /// `<number> | <percentage>`, a percentage as the number it is a
  /// hundredth of.
  private static func factor(_ cursor: inout ValueCursor) -> Double? {
    if let percent = cursor.consumePercentage() { return percent / 100 }
    return cursor.consumeNumber()
  }

  /// `<angle> | <zero>`, in degrees: the transform functions take a bare
  /// `0` for an angle (CSS Transforms 1, section 9).
  private static func angle(_ cursor: inout ValueCursor) -> Double? {
    if case .number(let number) = cursor.next?.tokenKind, number.value == 0 {
      _ = cursor.consume()
      return 0
    }
    return cursor.consumeAngle()
  }

  private static func length(_ cursor: inout ValueCursor) -> SpecifiedLength? {
    cursor.consumeLength(allowsPercentage: true)
  }
}
