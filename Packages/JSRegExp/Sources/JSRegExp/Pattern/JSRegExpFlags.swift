/// The flags of a regular expression (ECMA-262 22.2.3.3 RegExpInitialize, steps 5 to 10).
public struct JSRegExpFlags: OptionSet, Sendable, Hashable {
  public let rawValue: UInt8

  public init(rawValue: UInt8) {
    self.rawValue = rawValue
  }

  /// `d`: report the range of each capture (match indices).
  public static let hasIndices = JSRegExpFlags(rawValue: 1 << 0)
  /// `g`: search from `lastIndex` and advance it.
  public static let global = JSRegExpFlags(rawValue: 1 << 1)
  /// `i`: compare characters after Canonicalize.
  public static let ignoreCase = JSRegExpFlags(rawValue: 1 << 2)
  /// `m`: `^` and `$` also match at line terminators.
  public static let multiline = JSRegExpFlags(rawValue: 1 << 3)
  /// `s`: `.` also matches line terminators.
  public static let dotAll = JSRegExpFlags(rawValue: 1 << 4)
  /// `u`: a Unicode pattern, matched over code points.
  public static let unicode = JSRegExpFlags(rawValue: 1 << 5)
  /// `v`: a Unicode pattern with class set expressions.
  public static let unicodeSets = JSRegExpFlags(rawValue: 1 << 6)
  /// `y`: match only at `lastIndex`.
  public static let sticky = JSRegExpFlags(rawValue: 1 << 7)

  /// Either `u` or `v` (HasEitherUnicodeFlag).
  public var isUnicodeMode: Bool { !isDisjoint(with: [.unicode, .unicodeSets]) }

  /// Reads flags written as source text, such as `"gimsuy"`.
  ///
  /// - Throws: a `JSRegExpSyntaxError` for a code unit that is not one of `dgimsuvy`, for a
  ///   repeated flag, and for `u` together with `v` (RegExpInitialize steps 5 and 6, ParsePattern
  ///   step 1).
  public init(source: some Collection<UInt16>) throws(JSRegExpSyntaxError) {
    self = []
    for (offset, codeUnit) in source.enumerated() {
      guard let flag = Self.flag(for: codeUnit) else {
        throw JSRegExpSyntaxError(
          message: "Unknown regular expression flag '\(Self.describe(codeUnit))'", offset: offset)
      }
      guard !contains(flag) else {
        throw JSRegExpSyntaxError(
          message: "Repeated regular expression flag '\(Self.describe(codeUnit))'", offset: offset)
      }
      insert(flag)
    }
    if isSuperset(of: [.unicode, .unicodeSets]) {
      throw JSRegExpSyntaxError(
        message: "A regular expression may not have both the 'u' and 'v' flags", offset: 0)
    }
  }

  private static func flag(for codeUnit: UInt16) -> JSRegExpFlags? {
    switch codeUnit {
    case 0x64: .hasIndices
    case 0x67: .global
    case 0x69: .ignoreCase
    case 0x6D: .multiline
    case 0x73: .dotAll
    case 0x75: .unicode
    case 0x76: .unicodeSets
    case 0x79: .sticky
    default: nil
    }
  }

  private static func describe(_ codeUnit: UInt16) -> String {
    String(decoding: [codeUnit], as: UTF16.self)
  }
}
