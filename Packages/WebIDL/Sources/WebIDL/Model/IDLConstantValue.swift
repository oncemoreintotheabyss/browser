/// The value of a constant, or a constant used as a default value. Numbers keep the text they
/// were written with, so `0x1F` and `-0.0` survive; a binding converts them to the constant's type.
///
/// https://webidl.spec.whatwg.org/#prod-ConstValue
public enum IDLConstantValue: Sendable, Codable, Hashable {
  case boolean(Bool)

  /// Matched by the `decimal` regular expression.
  case decimal(String)

  /// `Infinity`, or `-Infinity` when negative.
  case infinity(isNegative: Bool)

  /// Matched by the `integer` regular expression.
  case integer(String)

  /// `NaN`.
  case notANumber
}

/// The default value of an optional argument or a dictionary member.
///
/// https://webidl.spec.whatwg.org/#prod-DefaultValue
public enum IDLDefaultValue: Sendable, Codable, Hashable {
  case constant(IDLConstantValue)

  /// `{}`.
  case emptyDictionary

  /// `[]`.
  case emptySequence

  case null

  /// A string, without its quotes.
  case string(String)

  case undefined
}
