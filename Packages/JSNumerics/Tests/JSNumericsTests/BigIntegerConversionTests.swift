import Testing

@testable import JSNumerics

@Suite struct BigIntegerConversionTests {
  @Test func toStringInEveryRadix() {
    var generator = SplitMix64(seed: 23)
    for _ in 0..<500 {
      let value = Int.random(in: Int.min + 1...Int.max, using: &generator)
      let radix = Int.random(in: 2...36, using: &generator)
      #expect(bigIntToString(BigInteger(value), radix: radix) == String(value, radix: radix))
    }
    #expect(bigIntToString(.zero) == "0")
    #expect(bigIntToString(BigInteger(-255), radix: 16) == "-ff")
  }

  @Test func toStringRoundTripsThroughLiteralValue() {
    var generator = SplitMix64(seed: 7)
    for _ in 0..<200 {
      let value = randomBigInteger(
        limbCount: Int.random(in: 1...10, using: &generator), using: &generator)
      let radix = Int.random(in: 2...36, using: &generator)
      let text = bigIntToString(value, radix: radix)
      let digits = text.utf16.drop { $0 == UInt16(UInt8(ascii: "-")) }
      let magnitude = bigIntLiteralValue(digits, radix: radix)
      #expect(magnitude == (value.isNegative ? -value : value), "\(text)")
    }
  }

  @Test func largeDecimalValues() {
    let text = "123456789012345678901234567890123456789"
    let value = bigIntLiteralValue(text.utf16, radix: 10)
    #expect(value.map { bigIntToString($0) } == text)
    #expect(value.map { bigIntToString($0, radix: 16) } == "5ce0e9a56015fec5aadfa328ae398115")
  }

  @Test func literalValueRejectsBadDigits() {
    #expect(bigIntLiteralValue("".utf16, radix: 10) == nil)
    #expect(bigIntLiteralValue("12".utf16, radix: 2) == nil)
    #expect(bigIntLiteralValue("FF".utf16, radix: 16) == BigInteger(255))
  }

  @Test func stringToBigInt() {
    let cases: [(String, BigInteger?)] = [
      ("", .zero), ("  \n\u{FEFF}", .zero), ("007", BigInteger(7)), ("-12", BigInteger(-12)),
      ("+12", BigInteger(12)), (" 0x1F ", BigInteger(31)), ("0B11", BigInteger(3)),
      ("0o17", BigInteger(15)),
      ("-0x1", nil), ("1n", nil), ("1.0", nil), ("1e3", nil), ("1_000", nil), ("Infinity", nil),
      ("-", nil), ("0x", nil), ("0b2", nil), ("- 1", nil), ("--1", nil),
    ]
    for (text, expected) in cases {
      #expect(JSNumerics.stringToBigInt(text.utf16) == expected, "\(text)")
    }
  }

  @Test func numberToBigInt() {
    #expect(JSNumerics.numberToBigInt(0) == .zero)
    #expect(JSNumerics.numberToBigInt(-0.0) == .zero)
    #expect(JSNumerics.numberToBigInt(-42) == BigInteger(-42))
    #expect(JSNumerics.numberToBigInt(0.5) == nil)
    #expect(JSNumerics.numberToBigInt(.nan) == nil)
    #expect(JSNumerics.numberToBigInt(.infinity) == nil)
    let maximum = JSNumerics.numberToBigInt(.greatestFiniteMagnitude).map {
      bigIntToString($0, radix: 16)
    }
    // (2^53 - 1) × 2^971, and 971 is 4 × 242 + 3.
    #expect(maximum == String(repeating: "f", count: 13) + "8" + String(repeating: "0", count: 242))
    #expect(JSNumerics.numberToBigInt(0x1p64).map { bigIntToString($0) } == "18446744073709551616")
  }

  @Test func bigIntToNumberRoundsToNearestEven() {
    #expect(bigIntToNumber(BigInteger(-42)) == -42)
    #expect(bigIntToNumber(.zero) == 0)
    // 2^53 + 1 is a tie between 2^53 and 2^53 + 2, and goes to the even 2^53.
    let tie = BigInteger(1 << 53) + BigInteger(1)
    #expect(bigIntToNumber(tie) == 0x1p53)
    #expect(bigIntToNumber(tie + BigInteger(2)) == 0x1p53 + 4)
    let huge = BigInteger(1).shiftedLeft(by: BigInteger(1024))
    #expect(huge.map { bigIntToNumber(-$0) } == -.infinity)
  }

  @Test func comparisonWithNumbers() {
    #expect(compareBigIntToNumber(BigInteger(1), .nan) == nil)
    #expect(compareBigIntToNumber(BigInteger(1), .infinity) == .less)
    #expect(compareBigIntToNumber(BigInteger(1), -.infinity) == .greater)
    #expect(compareBigIntToNumber(BigInteger(1), 1) == .equal)
    #expect(compareBigIntToNumber(BigInteger(1), 1.5) == .less)
    #expect(compareBigIntToNumber(BigInteger(2), 1.5) == .greater)
    #expect(compareBigIntToNumber(BigInteger(-2), -1.5) == .less)
    #expect(compareBigIntToNumber(BigInteger(-1), -1.5) == .greater)
    #expect(compareBigIntToNumber(.zero, -0.0) == .equal)
    let justAbove = BigInteger(1 << 53) + BigInteger(1)
    #expect(compareBigIntToNumber(justAbove, 0x1p53) == .greater)
  }

  @Test func asIntNAndAsUIntN() {
    #expect(bigIntAsIntN(bits: 0, BigInteger(5)) == .zero)
    #expect(bigIntAsIntN(bits: 8, BigInteger(255)) == BigInteger(-1))
    #expect(bigIntAsIntN(bits: 8, BigInteger(128)) == BigInteger(-128))
    #expect(bigIntAsIntN(bits: 8, BigInteger(127)) == BigInteger(127))
    #expect(bigIntAsIntN(bits: 8, BigInteger(-129)) == BigInteger(127))
    #expect(bigIntAsIntN(bits: 8, BigInteger(-128)) == BigInteger(-128))
    #expect(bigIntAsIntN(bits: 64, BigInteger(-1)) == BigInteger(-1))
    #expect(bigIntAsIntN(bits: Int(1) << 53 - 1, BigInteger(-7)) == BigInteger(-7))
    #expect(bigIntAsUIntN(bits: 0, BigInteger(-5)) == .zero)
    #expect(bigIntAsUIntN(bits: 8, BigInteger(-1)) == BigInteger(255))
    #expect(bigIntAsUIntN(bits: 8, BigInteger(256)) == .zero)
    #expect(bigIntAsUIntN(bits: 8, BigInteger(-256)) == .zero)
    #expect(
      bigIntAsUIntN(bits: 64, BigInteger(-1)).map { bigIntToString($0) } == "18446744073709551615")
    #expect(bigIntAsUIntN(bits: Int(1) << 53 - 1, BigInteger(7)) == BigInteger(7))
    #expect(bigIntAsUIntN(bits: Int(1) << 53 - 1, BigInteger(-1)) == nil)
  }

  @Test func intValue() {
    #expect(BigInteger(-5).intValue == -5)
    #expect(BigInteger(Int.max).intValue == Int.max)
    #expect((BigInteger(Int.max) + BigInteger(1)).intValue == nil)
  }
}
