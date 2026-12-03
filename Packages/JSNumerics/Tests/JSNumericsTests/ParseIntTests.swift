import Testing

@testable import JSNumerics

@Suite struct ParseIntTests {
  struct Call: Decodable {
    let string: String
    let radix: Int32
  }

  struct Case: Decodable {
    let file: String?
    let string: String
    let radix: Int32
    let expected: String?
    let sameAs: Call?
  }

  @Test(arguments: ["test262/parse-int.json", "parse-int.json"])
  func fixture(path: String) throws {
    let fixture = try Fixture<Case>(path)
    #expect(!fixture.cases.isEmpty)
    for testCase in fixture.cases {
      let actual = parseInt(testCase.string.utf16, radix: testCase.radix)
      let expected: Double
      if let sameAs = testCase.sameAs {
        expected = parseInt(sameAs.string.utf16, radix: sameAs.radix)
      } else {
        expected = try number(try #require(testCase.expected))
      }
      #expect(
        isSameValue(actual, expected),
        """
        \(testCase.string.debugDescription) in radix \(testCase.radix) gave \(actual), not \(expected); \
        from \(testCase.file ?? path)
        """
      )
    }
  }

  /// test/built-ins/parseInt/S15.1.2.2_A8.js: a code unit that is not a digit
  /// or a letter ends the number, whichever it is.
  @Test func anyCodeUnitThatIsNotADigitEndsTheNumber() {
    let prefix = Array("1Z".utf16)
    for codeUnit in UInt16.min...UInt16.max where CodeUnit.digitValue(codeUnit) == nil {
      #expect(parseInt(prefix + [codeUnit], radix: 36) == 71, "U+\(String(codeUnit, radix: 16))")
    }
  }

  /// test/built-ins/parseInt/S15.1.2.2_A6.1_T1.js and its siblings: the first
  /// code unit that is not a digit of the radix ends the number.
  @Test func digitsOfTheRadixAndNoOthers() {
    for radix in Int32(2)...36 {
      #expect(parseInt("10$1".utf16, radix: radix) == Double(radix))
      let largestDigit = String(radix - 1, radix: 36)
      #expect(parseInt(largestDigit.utf16, radix: radix) == Double(radix - 1))
      #expect(parseInt(largestDigit.uppercased().utf16, radix: radix) == Double(radix - 1))
      let tooLarge = String(radix, radix: 36)
      if radix < 36 {
        #expect(parseInt(tooLarge.utf16, radix: radix).isNaN)
        #expect(parseInt((largestDigit + tooLarge).utf16, radix: radix) == Double(radix - 1))
      }
    }
  }

  @Test func readsSwiftIntegersInEveryRadix() {
    var generator = SplitMix64(seed: 41)
    for _ in 0..<100_000 {
      let radix = Int.random(in: 2...36, using: &generator)
      // A random bit width, so that small and huge integers are equally likely.
      let shift = Int.random(in: 0..<128, using: &generator)
      let value = UInt128.random(in: .min ... .max, using: &generator) >> UInt128(shift)
      let text = String(value, radix: radix)
      let expected = Double(value)
      #expect(parseInt(text.utf16, radix: Int32(radix)) == expected, "\(text) in radix \(radix)")
      #expect(
        parseInt("-\(text.uppercased())!".utf16, radix: Int32(radix)) == -expected,
        "\(text) in radix \(radix)")
    }
  }

  /// Swift's decimal parser is correctly rounded, so it can check long decimal
  /// integers, including those that overflow to Infinity.
  @Test func longDecimalIntegersAgreeWithSwiftParser() throws {
    var generator = SplitMix64(seed: 42)
    for _ in 0..<5_000 {
      let digitCount = Int.random(in: 1...400, using: &generator)
      let text = String(
        (0..<digitCount).map { _ in Character(String(Int.random(in: 0...9, using: &generator))) })
      let expected = try #require(Double(text))
      #expect(parseInt(text.utf16) == expected, "\(text)")
      #expect(parseInt(text.utf16, radix: 10) == expected, "\(text)")
    }
  }

  @Test func overflowsToInfinityInEveryRadix() {
    for radix in Int32(2)...36 {
      let digits = String(repeating: "1", count: 1100)
      #expect(parseInt(digits.utf16, radix: radix) == .infinity)
      #expect(parseInt("-\(digits)".utf16, radix: radix) == -.infinity)
    }
  }
}
