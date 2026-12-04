import Testing

@testable import JSNumerics

@Suite struct NumericLiteralValueTests {
  /// One literal and what is known about it: its value as a Number
  /// (`expected`) or as another literal (`sameAs`), that it is not a literal
  /// (`invalid`), or that it is one of the legacy forms (`legacy`).
  struct Case: Decodable {
    let file: String?
    let literal: String
    let expected: String?
    let sameAs: String?
    let invalid: Bool?
    let legacy: Bool?
  }

  @Test(arguments: ["test262/numeric-literals.json", "numeric-literals.json"])
  func fixture(path: String) throws {
    let fixture = try Fixture<Case>(path)
    #expect(!fixture.cases.isEmpty)
    for testCase in fixture.cases {
      let comment: Comment = "\(testCase.literal.debugDescription) from \(testCase.file ?? path)"
      let actual = numericLiteralValue(testCase.literal.utf16)
      if testCase.invalid == true {
        #expect(actual == nil, comment)
        continue
      }
      let literal = try #require(actual, comment)
      // Upstream tests that only assert a value do not say whether the
      // literal is legacy; the fixture written for this package always does.
      if let legacy = testCase.legacy ?? (testCase.file == nil ? false : nil) {
        #expect(literal.isLegacy == legacy, comment)
      }
      if let expected = testCase.expected {
        #expect(isSameValue(literal.value, try number(expected)), comment)
      }
      if let sameAs = testCase.sameAs {
        let other = try #require(numericLiteralValue(sameAs.utf16), comment)
        #expect(isSameValue(literal.value, other.value), comment)
      }
    }
  }

  /// A decimal literal without separators is also a StringNumericLiteral, and
  /// the two must agree on its value.
  @Test func decimalLiteralsAgreeWithStringToNumber() throws {
    var generator = SplitMix64(seed: 50)
    for _ in 0..<100_000 {
      let input = abs(generator.nextDoubleWithRandomBits())
      guard input.isFinite else { continue }
      let text = numberToString(input)
      let literal = try #require(numericLiteralValue(text.utf16), "\(text)")
      #expect(literal.value == input, "\(text)")
      #expect(!literal.isLegacy, "\(text)")
    }
  }

  @Test func separatorsDoNotChangeTheValue() throws {
    var generator = SplitMix64(seed: 51)
    for _ in 0..<20_000 {
      let value = generator.next() >> UInt64.random(in: 0..<64, using: &generator)
      for (prefix, radix) in [("", 10), ("0b", 2), ("0o", 8), ("0x", 16)] {
        let digits = String(value, radix: radix)
        let separated = digits.map(String.init).joined(separator: "_")
        let plain = try #require(numericLiteralValue((prefix + digits).utf16), "\(prefix)\(digits)")
        let withSeparators = try #require(
          numericLiteralValue((prefix + separated).utf16), "\(prefix)\(separated)")
        #expect(plain.value == Double(value), "\(prefix)\(digits)")
        #expect(withSeparators.value == Double(value), "\(prefix)\(separated)")
      }
    }
  }
}
