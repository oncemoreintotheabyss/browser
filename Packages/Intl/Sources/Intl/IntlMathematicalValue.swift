/// What ToIntlMathematicalValue gives for a number to format: an exact
/// decimal (negative zero included), an infinity, or not-a-number.
///
/// ECMA-402 section 15.5.16: <https://tc39.es/ecma402/#sec-tointlmathematicalvalue>
public enum IntlMathematicalValue: Hashable, Sendable {
  case finite(DecimalValue)
  case infinity(isNegative: Bool)
  case nan
}
