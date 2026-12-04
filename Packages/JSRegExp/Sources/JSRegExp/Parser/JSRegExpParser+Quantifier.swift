/// Quantifier and QuantifierPrefix (22.2.1), and the early error on `{n,m}` with n > m (22.2.1.1).
extension JSRegExpParser {
  /// A Quantifier, or nil (reading nothing) if none is next.
  mutating func parseQuantifier() throws(JSRegExpSyntaxError) -> JSRegExpQuantifier? {
    let bounds: (minimum: Int, maximum: Int?)
    if consume("*") {
      bounds = (0, nil)
    } else if consume("+") {
      bounds = (1, nil)
    } else if consume("?") {
      bounds = (0, 1)
    } else if let braced = try parseBracedQuantifier() {
      bounds = braced
    } else {
      return nil
    }
    let isGreedy = !consume("?")
    return JSRegExpQuantifier(minimum: bounds.minimum, maximum: bounds.maximum, isGreedy: isGreedy)
  }

  /// `{n}`, `{n,}`, or `{n,m}`. Returns nil, reading nothing, if the text there is not one of
  /// these, which without [UnicodeMode] makes the `{` a literal character.
  ///
  /// - Throws: a `JSRegExpSyntaxError` when n is greater than m.
  mutating func parseBracedQuantifier() throws(JSRegExpSyntaxError) -> (Int, Int?)? {
    let start = position
    guard consume("{"), let minimum = parseDecimalDigits() else {
      position = start
      return nil
    }
    var maximum: DecimalDigits? = minimum
    if consume(",") {
      maximum = parseDecimalDigits()
    }
    guard consume("}") else {
      position = start
      return nil
    }
    if let maximum, maximum < minimum {
      throw error("Numbers out of order in {} quantifier", at: start)
    }
    return (minimum.value, maximum?.value)
  }

  /// DecimalDigits, or nil if no digit is next.
  private mutating func parseDecimalDigits() -> DecimalDigits? {
    var digits: [UInt32] = []
    while let character = peek(), (0x30...0x39).contains(character) {
      digits.append(character - 0x30)
      position += 1
    }
    return digits.isEmpty ? nil : DecimalDigits(digits: digits)
  }
}
