import Infra

/// The An+B notation of CSS Syntax Level 3, section 6 "The An+B
/// microsyntax", as used by `:nth-child()` and its relatives.
///
/// It stands for the positions `step × n + offset` in a list, for every
/// integer `n` of zero or more, where the first position is 1.
public struct CSSAnPlusB: Sendable, Hashable {
  /// The specification's A: the step between positions.
  public var step: Int

  /// The specification's B: the offset of the first position.
  public var offset: Int

  public init(step: Int, offset: Int) {
    self.step = step
    self.offset = offset
  }

  /// Matches component values against the `<an+b>` type (section 6.2).
  ///
  /// The whole of `values` has to match; whitespace at either end is
  /// ignored. For `:nth-child(2n+1 of .item)`, pass the values before the
  /// `of`.
  ///
  /// - Returns: `nil` when `values` is not an An+B.
  public init?(_ values: [CSSComponentValue]) {
    var kinds: [CSSToken.Kind] = []
    for value in values {
      // A function or a block is never part of an An+B.
      guard let kind = value.tokenKind else { return nil }
      kinds.append(kind)
    }
    var matcher = CSSAnPlusBMatcher(kinds: kinds[...])
    guard let match = matcher.match() else { return nil }
    self.init(step: Self.clamped(match.step), offset: Self.clamped(match.offset))
  }

  /// The value closest to `value` in the range of a 32-bit signed integer,
  /// which is what browsers keep A and B in. CSS Values Level 4, section 4,
  /// asks for a value out of range to be clamped rather than rejected.
  private static func clamped(_ value: Int) -> Int {
    min(max(value, Int(Int32.min)), Int(Int32.max))
  }
}

/// Matches tokens against the clauses of the `<an+b>` production.
///
/// Every clause starts with something that gives A, and often B as well.
/// What may follow depends only on whether that start ended in `n` or in
/// `n-`, so the clauses are matched as a start and then a rest.
private struct CSSAnPlusBMatcher {
  /// The tokens not matched yet.
  var kinds: ArraySlice<CSSToken.Kind>

  /// What the first one or two tokens of an An+B say.
  enum Start {
    /// All there is: `odd`, `even`, an integer, or something ending in
    /// `n-<digits>`.
    case complete(CSSAnPlusB)
    /// It ended in `n`. An offset may follow.
    case step(Int)
    /// It ended in `n-`. The digits of the offset must follow.
    case stepAndMinusSign(Int)
  }

  mutating func match() -> CSSAnPlusB? {
    skipWhitespace()
    guard let start = matchStart() else { return nil }
    let result: CSSAnPlusB?
    switch start {
    case .complete(let complete):
      result = complete
    case .step(let step):
      result = matchOptionalOffset().map { CSSAnPlusB(step: step, offset: $0) }
    case .stepAndMinusSign(let step):
      result = matchSignlessInteger().map { CSSAnPlusB(step: step, offset: -$0) }
    }
    skipWhitespace()
    return kinds.isEmpty ? result : nil
  }

  private mutating func matchStart() -> Start? {
    switch kinds.popFirst() {
    case .number(let number):
      return Self.integer(number).map { .complete(CSSAnPlusB(step: 0, offset: $0)) }
    case .dimension(let number, let unit):
      return Self.integer(number).flatMap { Self.start(step: $0, name: unit.asciiLowercased()) }
    case .identifier(let name):
      return Self.start(identifier: name.asciiLowercased())
    case .delimiter("+"):
      // No whitespace is allowed between this `+` and the `n` after it.
      guard case .identifier(let name) = kinds.popFirst() else { return nil }
      return Self.start(step: 1, name: name.asciiLowercased())
    default:
      return nil
    }
  }

  /// The start an identifier makes: `odd`, `even`, or a name starting with
  /// `n` or `-n`. `identifier` is lowercase.
  private static func start(identifier: String) -> Start? {
    switch identifier {
    case "even": .complete(CSSAnPlusB(step: 2, offset: 0))
    case "odd": .complete(CSSAnPlusB(step: 2, offset: 1))
    default:
      if identifier.hasPrefix("-") {
        start(step: -1, name: String(identifier.dropFirst()))
      } else {
        start(step: 1, name: identifier)
      }
    }
  }

  /// The start that `n`, `n-`, or `n-<digits>` makes after a step. `name`
  /// is lowercase.
  private static func start(step: Int, name: String) -> Start? {
    if name == "n" {
      return .step(step)
    }
    if name == "n-" {
      return .stepAndMinusSign(step)
    }
    guard name.hasPrefix("n-") else { return nil }
    let digits = name.dropFirst(2)
    guard !digits.isEmpty, digits.utf8.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }) else {
      return nil
    }
    let offset = Int(digits) ?? Int(Int32.max) + 1
    return .complete(CSSAnPlusB(step: step, offset: -offset))
  }

  /// What may follow an `n`: nothing, a signed integer, or a `+` or `-` and
  /// then a signless integer.
  private mutating func matchOptionalOffset() -> Int? {
    skipWhitespace()
    guard let next = kinds.popFirst() else { return 0 }
    switch next {
    case .number(let number) where number.sign != nil: return Self.integer(number)
    case .delimiter("+"): return matchSignlessInteger()
    case .delimiter("-"): return matchSignlessInteger().map { -$0 }
    default: return nil
    }
  }

  /// `<signless-integer>`: an integer written without a sign.
  private mutating func matchSignlessInteger() -> Int? {
    skipWhitespace()
    guard case .number(let number) = kinds.popFirst(), number.sign == nil else { return nil }
    return Self.integer(number)
  }

  private mutating func skipWhitespace() {
    while kinds.first == .whitespace {
      kinds.removeFirst()
    }
  }

  /// The value of a number whose type flag is "integer", brought into a
  /// range wider than the one ``CSSAnPlusB`` clamps to, so that a huge
  /// value still clamps to the right end.
  private static func integer(_ number: CSSNumericValue) -> Int? {
    guard number.isInteger else { return nil }
    let limit = Double(1 << 40)
    return Int(min(max(number.value, -limit), limit))
  }
}
