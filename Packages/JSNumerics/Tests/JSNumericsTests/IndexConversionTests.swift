import Testing

@testable import JSNumerics

@Suite struct IndexConversionTests {
  @Test func toAbsoluteIndexCountsNegativesFromTheEnd() {
    #expect(toAbsoluteIndex(0, length: 10) == 0)
    #expect(toAbsoluteIndex(3.9, length: 10) == 3)
    #expect(toAbsoluteIndex(-1, length: 10) == 9)
    #expect(toAbsoluteIndex(-1.9, length: 10) == 9)
    #expect(toAbsoluteIndex(-10, length: 10) == 0)
    #expect(toAbsoluteIndex(-0.5, length: 10) == 0)
    #expect(toAbsoluteIndex(.nan, length: 10) == 0)
  }

  @Test func toAbsoluteIndexDoesNotClamp() {
    #expect(toAbsoluteIndex(11, length: 10) == 11)
    #expect(toAbsoluteIndex(-11, length: 10) == -1)
    #expect(toAbsoluteIndex(.infinity, length: 10) == .infinity)
    #expect(toAbsoluteIndex(-.infinity, length: 10) == -.infinity)
  }

  @Test func toClampedIndexStaysWithinTheLength() {
    #expect(toClampedIndex(0, length: 10) == 0)
    #expect(toClampedIndex(3.9, length: 10) == 3)
    #expect(toClampedIndex(10, length: 10) == 10)
    #expect(toClampedIndex(11, length: 10) == 10)
    #expect(toClampedIndex(1e300, length: 10) == 10)
    #expect(toClampedIndex(.infinity, length: 10) == 10)
    #expect(toClampedIndex(-1, length: 10) == 9)
    #expect(toClampedIndex(-10, length: 10) == 0)
    #expect(toClampedIndex(-11, length: 10) == 0)
    #expect(toClampedIndex(-1e300, length: 10) == 0)
    #expect(toClampedIndex(-.infinity, length: 10) == 0)
    #expect(toClampedIndex(.nan, length: 10) == 0)
    #expect(toClampedIndex(5, length: 0) == 0)
    #expect(toClampedIndex(-5, length: 0) == 0)
    #expect(toClampedIndex(.infinity, length: maximumSafeInteger) == maximumSafeInteger)
    #expect(toClampedIndex(-1, length: maximumSafeInteger) == maximumSafeInteger - 1)
  }

  @Test func canonicalNumericStringsAreWhatNumberToStringWrites() {
    let canonical: [(String, Double)] = [
      ("0", 0), ("1", 1), ("-1", -1), ("1.5", 1.5), ("0.1", 0.1), ("1e+21", 1e21), ("1e-7", 1e-7),
      ("4294967295", 4_294_967_295), ("9007199254740992", 9_007_199_254_740_992),
      ("Infinity", .infinity), ("-Infinity", -.infinity),
    ]
    for (text, expected) in canonical {
      #expect(canonicalNumericIndexString(text.utf16) == expected, "\(text)")
    }
    #expect(canonicalNumericIndexString("NaN".utf16)?.isNaN == true)
  }

  @Test func negativeZeroIsCanonical() {
    let negativeZero = canonicalNumericIndexString("-0".utf16)
    #expect(negativeZero == 0 && negativeZero?.sign == .minus)
  }

  @Test func otherSpellingsOfANumberAreNotCanonical() {
    let notCanonical = [
      "", " ", "01", "1.0", "+1", "1e21", "1E+21", "1e+021", " 1", "1 ", "0x10", "1_000", ".5",
      "5.", "-0.0",
      "+0", "9007199254740993", "0.30000000000000004000", "infinity", "+Infinity", "nan", "abc",
    ]
    for text in notCanonical {
      #expect(canonicalNumericIndexString(text.utf16) == nil, "\(text.debugDescription)")
    }
  }

  @Test func everyNumberToStringResultIsCanonical() {
    var generator = SplitMix64(seed: 80)
    for _ in 0..<50_000 {
      let input = generator.nextDoubleWithRandomBits()
      guard !input.isNaN, input != 0 else { continue }
      #expect(canonicalNumericIndexString(numberToString(input).utf16) == input, "\(input)")
    }
  }
}
