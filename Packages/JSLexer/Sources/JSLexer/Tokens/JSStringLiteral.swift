/// A `StringLiteral`.
public struct JSStringLiteral: Sendable, Hashable {
  /// The literal's String value (SV) as UTF-16 code units. Not a Swift `String` because an ECMAScript
  /// string may hold lone surrogates, as in `"\uD800"`.
  public var value: [UInt16]

  /// Whether the literal contains an escape sequence or a line continuation. A directive such as
  /// `"use strict"` only counts when this is false.
  public var containsEscape: Bool

  /// Whether the literal contains a `LegacyOctalEscapeSequence` (`\1`, `\07`, ...) or a
  /// `NonOctalDecimalEscapeSequence` (`\8`, `\9`). A Syntax Error in strict mode code, which the parser reports.
  public var containsLegacyOctalEscape: Bool

  public init(
    value: [UInt16], containsEscape: Bool = false, containsLegacyOctalEscape: Bool = false
  ) {
    self.value = value
    self.containsEscape = containsEscape
    self.containsLegacyOctalEscape = containsLegacyOctalEscape
  }
}
