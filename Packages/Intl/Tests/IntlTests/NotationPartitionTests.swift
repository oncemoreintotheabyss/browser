import Intl
import Testing

@Suite struct NotationPartitionTests {
  static let digits = NumberDigitOptions(roundingType: .fractionDigits)
  /// The digit options SetNumberFormatDigitOptions gives the compact
  /// notation by default.
  static let compactDigits = NumberDigitOptions(
    maximumFractionDigits: 0, maximumSignificantDigits: 2, roundingType: .morePrecision)

  func options(
    locale: String = "en", notation: NumberNotation, grouping: NumberGrouping = .auto,
    digits: NumberDigitOptions = digits
  ) -> NumberFormatOptions {
    NumberFormatOptions(
      locale: locale, numberingSystem: "latn", style: .decimal, signDisplay: .auto,
      grouping: grouping, digitOptions: digits, notation: notation)
  }

  func compact(locale: String = "en", _ display: CompactDisplay) -> NumberFormatOptions {
    options(
      locale: locale, notation: .compact(display), grouping: .min2, digits: Self.compactDigits)
  }

  func written(_ text: String, _ options: NumberFormatOptions) -> String {
    partitionNumberPattern(.finite(DecimalValue(parsing: text)!), options).map(\.value).joined()
  }

  @Test func scientificWritesOneDigitBeforeThePoint() {
    let parts = partitionNumberPattern(
      .finite(DecimalValue(parsing: "0.000345")!), options(notation: .scientific))
    #expect(
      parts == [
        NumberFormatPart(type: .integer, value: "3"),
        NumberFormatPart(type: .decimal, value: "."),
        NumberFormatPart(type: .fraction, value: "45"),
        NumberFormatPart(type: .exponentSeparator, value: "E"),
        NumberFormatPart(type: .exponentMinusSign, value: "-"),
        NumberFormatPart(type: .exponentInteger, value: "4"),
      ])
  }

  @Test func engineeringTakesAMultipleOfThree() {
    #expect(written("0.000345", options(notation: .engineering)) == "345E-6")
    #expect(written("543211.1", options(notation: .engineering)) == "543.211E3")
    #expect(written("3.45", options(notation: .engineering)) == "3.45E0")
  }

  @Test func roundingThatCarriesMovesTheExponent() {
    #expect(written("9.9999", options(notation: .scientific)) == "1E1")
  }

  @Test func compactShortAbbreviatesThePowerOfTen() {
    #expect(written("987654321", compact(.short)) == "988M")
    #expect(written("9876", compact(.short)) == "9.9K")
    #expect(written("159", compact(.short)) == "159")
    #expect(written("1.59", compact(.short)) == "1.6")
  }

  @Test func compactLongWritesAWord() {
    let parts = partitionNumberPattern(.finite(DecimalValue(parsing: "98765")!), compact(.long))
    #expect(
      parts == [
        NumberFormatPart(type: .integer, value: "99"),
        NumberFormatPart(type: .literal, value: " "),
        NumberFormatPart(type: .compact, value: "thousand"),
      ])
  }

  @Test func compactRoundingThatCarriesTakesTheNextPattern() {
    #expect(written("999999", compact(.short)) == "1M")
  }

  @Test func compactPatternsAreUnquotedAndTakeThePluralForm() {
    #expect(written("987654321", compact(locale: "de", .short)) == "988\u{A0}Mio.")
    #expect(written("1000000", compact(locale: "de", .long)) == "1 Million")
    #expect(written("9876", compact(locale: "de", .short)) == "9876")
  }

  @Test func compactPatternsOfTenThousand() {
    #expect(written("98765432", compact(locale: "ja", .short)) == "9877万")
  }
}
