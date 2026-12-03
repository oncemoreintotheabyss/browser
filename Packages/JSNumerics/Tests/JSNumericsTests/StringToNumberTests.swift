import Testing

@testable import JSNumerics

@Suite struct StringToNumberTests {
  struct Case: Decodable {
    let file: String?
    let string: String
    let expected: String
  }

  @Test(arguments: ["test262/string-to-number.json", "string-to-number.json"])
  func fixture(path: String) throws {
    let fixture = try Fixture<Case>(path)
    #expect(!fixture.cases.isEmpty)
    for testCase in fixture.cases {
      let expected = try number(testCase.expected)
      let actual = stringToNumber(testCase.string.utf16)
      #expect(
        isSameValue(actual, expected),
        "\(testCase.string.debugDescription) gave \(actual), not \(expected); from \(testCase.file ?? path)"
      )
    }
  }

  @Test func loneSurrogatesAreNotNumbers() {
    let highSurrogate: UInt16 = 0xD800
    let lowSurrogate: UInt16 = 0xDC00
    let one = UInt16(UInt8(ascii: "1"))
    #expect(stringToNumber([highSurrogate]).isNaN)
    #expect(stringToNumber([one, lowSurrogate]).isNaN)
    #expect(stringToNumber([lowSurrogate, one]).isNaN)
  }

  @Test func readsBackWhatNumberToStringWrites() {
    var generator = SplitMix64(seed: 30)
    for _ in 0..<200_000 {
      let input = generator.nextDoubleWithRandomBits()
      let text = numberToString(input)
      let expected = input == 0 ? 0 : input
      #expect(isSameValue(stringToNumber(text.utf16), expected), "\(text)")
    }
  }

  /// The largest Number is 2^1024 - 2^971: in hexadecimal, 53 one bits and
  /// then zeros, 256 digits in all. Halfway from there to 2^1024 is where
  /// rounding starts to give Infinity.
  @Test func roundsHexadecimalAtTheTopOfTheRange() {
    let zeros = String(repeating: "0", count: 242)
    let effs = String(repeating: "f", count: 242)
    let largest = Double.greatestFiniteMagnitude
    #expect(stringToNumber("0xfffffffffffff8\(zeros)".utf16) == largest)
    #expect(stringToNumber("0xfffffffffffffb\(effs)".utf16) == largest)
    #expect(stringToNumber("0xfffffffffffffc\(zeros)".utf16) == .infinity)
    #expect(stringToNumber("0x1\(zeros)00000000000000".utf16) == .infinity)
  }

  /// Swift reads C99 hexadecimal floats, correctly rounded, so "0x...p0" is
  /// an independent reading of the same integer.
  @Test func nonDecimalIntegersAgreeWithHexadecimalFloats() throws {
    var generator = SplitMix64(seed: 31)
    for _ in 0..<50_000 {
      let digitCount = Int.random(in: 1...40, using: &generator)
      let digits = (0..<digitCount).map { _ in UInt8.random(in: 0..<16, using: &generator) }
      let hexadecimal = String(digits.map { Character(Unicode.Scalar(digitCharacter($0))) })
      let binary = digits.map { digit in
        let bits = String(digit, radix: 2)
        return String(repeating: "0", count: 4 - bits.count) + bits
      }.joined()
      let expected = try #require(Double("0x\(hexadecimal)p0"))
      #expect(stringToNumber("0x\(hexadecimal)".utf16) == expected, "0x\(hexadecimal)")
      #expect(stringToNumber("0X\(hexadecimal.uppercased())".utf16) == expected, "0X\(hexadecimal)")
      #expect(stringToNumber("0b\(binary)".utf16) == expected, "0b\(binary)")
    }
  }

  /// The hardest decimal inputs are those at or next to the point halfway
  /// between two adjacent Numbers, which takes hundreds of digits to write
  /// exactly. Exactly halfway rounds to the even significand; one digit more
  /// or less must tip it.
  @Test func roundsCorrectlyAroundHalfwayPoints() {
    var generator = SplitMix64(seed: 33)
    for _ in 0..<3_000 {
      let lower = abs(generator.nextDoubleWithRandomBits())
      guard lower.isFinite, lower != 0, lower < .greatestFiniteMagnitude else { continue }
      let upper = lower.nextUp
      // Halfway between `significand × 2^exponent` and the next one up.
      let (significand, exponent) = lower.integerSignificandAndExponent
      let halfway = ExactDecimal(significand: significand * 2 + 1, exponent: exponent - 1)
      let even = significand.isMultiple(of: 2) ? lower : upper

      let digits = halfway.digits.map(String.init).joined()
      // The last digit is never zero, so lowering it by one and appending a
      // nine gives a value a tenth of a last place below halfway.
      let lastDigit = halfway.digits[halfway.digits.count - 1]
      let justBelow = halfway.digits.dropLast().map(String.init).joined() + "\(lastDigit - 1)9"
      #expect(stringToNumber("0.\(digits)e\(halfway.pointPosition)".utf16) == even, "\(lower)")
      #expect(stringToNumber("0.\(digits)1e\(halfway.pointPosition)".utf16) == upper, "\(lower)")
      #expect(stringToNumber("0.\(justBelow)e\(halfway.pointPosition)".utf16) == lower, "\(lower)")
    }
  }

  @Test func octalIntegersAgreeWithHexadecimalFloats() throws {
    var generator = SplitMix64(seed: 32)
    for _ in 0..<50_000 {
      // Four octal digits are three hexadecimal digits.
      let groupCount = Int.random(in: 1...12, using: &generator)
      let values = (0..<groupCount).map { _ in UInt16.random(in: 0..<4096, using: &generator) }
      let octal = values.map { value in
        let digits = String(value, radix: 8)
        return String(repeating: "0", count: 4 - digits.count) + digits
      }.joined()
      let hexadecimal = values.map { value in
        let digits = String(value, radix: 16)
        return String(repeating: "0", count: 3 - digits.count) + digits
      }.joined()
      let expected = try #require(Double("0x\(hexadecimal)p0"))
      #expect(stringToNumber("0o\(octal)".utf16) == expected, "0o\(octal)")
    }
  }
}
