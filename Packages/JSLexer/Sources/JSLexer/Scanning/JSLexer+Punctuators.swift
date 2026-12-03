/// Spec: "Punctuators".
extension JSLexer {
  /// For each ASCII code unit, the punctuators that start with it, longest first.
  private static let punctuatorsByFirstByte: [[(bytes: [UInt8], punctuator: JSPunctuator)]] = {
    var table = [[(bytes: [UInt8], punctuator: JSPunctuator)]](repeating: [], count: 128)
    for punctuator in JSPunctuator.allCases {
      let bytes = Array(punctuator.rawValue.utf8)
      table[Int(bytes[0])].append((bytes, punctuator))
    }
    return table.map { candidates in candidates.sorted { $0.bytes.count > $1.bytes.count } }
  }()

  /// Scans the longest punctuator at `offset`.
  mutating func scanPunctuator() throws(JSLexicalError) -> JSPunctuator {
    guard let first = peek(), first < 0x80 else { throw error(.unexpectedCharacter) }
    for candidate in Self.punctuatorsByFirstByte[Int(first)] where isAt(candidate.bytes) {
      // `?.` followed by a digit is `?` and a number, so that `a?.5:1` is a conditional.
      if candidate.punctuator == .optionalChaining, let next = peek(2), ASCII.isDecimalDigit(next) {
        continue
      }
      offset += candidate.bytes.count
      return candidate.punctuator
    }
    throw error(.unexpectedCharacter)
  }
}
