import Intl
import Testing

@Suite struct FormatNumericToStringTests {
  static let fractionDigits = NumberDigitOptions(
    minimumFractionDigits: 0, maximumFractionDigits: 3, roundingType: .fractionDigits)

  static func format(_ number: String, _ options: NumberDigitOptions) throws -> FormattedNumeric {
    let value = try #require(DecimalValue(parsing: number))
    return formatNumericToString(value, options)
  }

  @Test(arguments: [
    ("1", "1"),
    ("1.5", "1.5"),
    ("1.2345", "1.235"),
    ("0.0004", "0"),
    ("0.0005", "0.001"),
    ("1234567.891", "1234567.891"),
    ("1e+21", "1000000000000000000000"),
    ("1.5e-7", "0"),
    ("-2.5", "2.5"),
    ("-0", "0"),
  ])
  func roundsToFractionDigits(number: String, formatted: String) throws {
    #expect(try Self.format(number, Self.fractionDigits).formatted == formatted)
  }

  @Test func keepsTheSignInTheRoundedValue() throws {
    let negativeZero = try Self.format("-0.0001", Self.fractionDigits).rounded
    #expect(negativeZero.isNegative && negativeZero.isZero)
    #expect(try Self.format("-2.5", Self.fractionDigits).rounded == DecimalValue(parsing: "-2.5"))
  }

  @Test(arguments: [
    (NumberRoundingMode.ceil, "1.5", "2", "-1"),
    (.floor, "1.5", "1", "-2"),
    (.expand, "1.1", "2", "-2"),
    (.trunc, "1.9", "1", "-1"),
    (.halfCeil, "2.5", "3", "-2"),
    (.halfFloor, "2.5", "2", "-3"),
    (.halfExpand, "2.5", "3", "-3"),
    (.halfTrunc, "2.5", "2", "-2"),
    (.halfEven, "2.5", "2", "-2"),
    (.halfEven, "3.5", "4", "-4"),
    (.halfEven, "2.51", "3", "-3"),
  ])
  func roundsInEachMode(
    mode: NumberRoundingMode, number: String, positive: String, negative: String
  )
    throws
  {
    let options = NumberDigitOptions(
      minimumFractionDigits: 0, maximumFractionDigits: 0, roundingMode: mode,
      roundingType: .fractionDigits)
    #expect(try Self.format(number, options).rounded == DecimalValue(parsing: positive))
    #expect(try Self.format("-" + number, options).rounded == DecimalValue(parsing: negative))
  }

  @Test(arguments: [
    ("123.456", 1, 3, "123"),
    ("123.456", 1, 5, "123.46"),
    ("0.000123456", 1, 2, "0.00012"),
    ("9.99", 1, 2, "10"),
    ("1.5", 3, 3, "1.50"),
    ("0", 2, 3, "0.0"),
    ("0", 1, 1, "0"),
    ("123456", 1, 2, "120000"),
  ])
  func roundsToSignificantDigits(number: String, minimum: Int, maximum: Int, formatted: String)
    throws
  {
    let options = NumberDigitOptions(
      minimumSignificantDigits: minimum, maximumSignificantDigits: maximum,
      roundingType: .significantDigits)
    #expect(try Self.format(number, options).formatted == formatted)
  }

  @Test func padsTheIntegerDigits() throws {
    let options = NumberDigitOptions(
      minimumIntegerDigits: 3, minimumFractionDigits: 2, maximumFractionDigits: 2,
      roundingType: .fractionDigits)
    #expect(try Self.format("1.5", options).formatted == "001.50")
  }

  @Test func roundsToAnIncrement() throws {
    let options = NumberDigitOptions(
      minimumFractionDigits: 2, maximumFractionDigits: 2, roundingIncrement: 25,
      roundingType: .fractionDigits)
    #expect(try Self.format("1.13", options).formatted == "1.25")
    #expect(try Self.format("1.12", options).formatted == "1.00")
    #expect(try Self.format("1.99", options).formatted == "2.00")
  }

  @Test func stripsTheFractionOfAnInteger() throws {
    let options = NumberDigitOptions(
      minimumFractionDigits: 2, maximumFractionDigits: 2, roundingType: .fractionDigits,
      trailingZeroDisplay: .stripIfInteger)
    #expect(try Self.format("1.001", options).formatted == "1")
    #expect(try Self.format("1.5", options).formatted == "1.50")
  }

  @Test(arguments: [
    (NumberRoundingType.morePrecision, "1.23456", 4, 2, "1.2346"),
    (.lessPrecision, "1.23456", 4, 2, "1.2"),
    (.morePrecision, "12345.678", 2, 5, "12345.68"),
    (.lessPrecision, "12345.678", 2, 5, "12346"),
  ])
  func choosesBetweenFractionAndSignificantDigits(
    type: NumberRoundingType, number: String, maximumFraction: Int, maximumSignificant: Int,
    formatted: String
  ) throws {
    let options = NumberDigitOptions(
      minimumFractionDigits: 0, maximumFractionDigits: maximumFraction,
      minimumSignificantDigits: 1, maximumSignificantDigits: maximumSignificant,
      roundingType: type)
    #expect(try Self.format(number, options).formatted == formatted)
  }

  @Test func givesTheRoundedValue() throws {
    let value = try #require(DecimalValue(parsing: "2.675"))
    let options = NumberDigitOptions(
      minimumFractionDigits: 0, maximumFractionDigits: 2, roundingType: .fractionDigits)
    #expect(formatNumericToString(value, options).rounded == DecimalValue(parsing: "2.68"))
  }

  @Test(arguments: ["", "-", "1..2", "e5", "1e", "abc", "Infinity", "1.", ".5"])
  func rejectsWhatIsNotADecimal(text: String) {
    #expect(DecimalValue(parsing: text) == nil)
  }
}
