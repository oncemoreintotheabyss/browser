import Intl
import Testing

@Suite struct UnitPartitionTests {
  func options(locale: String = "en", unit: String, display: UnitDisplay = .short)
    -> NumberFormatOptions
  {
    NumberFormatOptions(
      locale: locale, numberingSystem: "latn",
      style: .unit(UnitFormatOptions(unit: unit, display: display)), signDisplay: .auto,
      grouping: .auto, digitOptions: NumberDigitOptions(roundingType: .fractionDigits))
  }

  func number(_ text: String) -> IntlMathematicalValue {
    .finite(DecimalValue(parsing: text)!)
  }

  func written(_ text: String, _ options: NumberFormatOptions) -> String {
    partitionNumberPattern(number(text), options).map(\.value).joined()
  }

  @Test func aUnitFollowsTheNumberAfterALiteralSpace() {
    let parts = partitionNumberPattern(number("-987"), options(unit: "kilometer-per-hour"))
    #expect(
      parts == [
        NumberFormatPart(type: .minusSign, value: "-"),
        NumberFormatPart(type: .integer, value: "987"),
        NumberFormatPart(type: .literal, value: " "),
        NumberFormatPart(type: .unit, value: "km/h"),
      ])
  }

  @Test func theLongDisplayTakesThePluralForm() {
    let long = options(unit: "kilometer-per-hour", display: .long)
    #expect(written("1", long) == "1 kilometer per hour")
    #expect(written("2", long) == "2 kilometers per hour")
  }

  @Test func theNarrowDisplayHasNoSpace() {
    #expect(written("987", options(unit: "kilometer-per-hour", display: .narrow)) == "987km/h")
  }

  @Test func aUnitMayComeBeforeTheNumber() {
    let parts = partitionNumberPattern(
      number("987"), options(locale: "ko", unit: "kilometer-per-hour", display: .long))
    #expect(
      parts == [
        NumberFormatPart(type: .unit, value: "시속"),
        NumberFormatPart(type: .literal, value: " "),
        NumberFormatPart(type: .integer, value: "987"),
        NumberFormatPart(type: .unit, value: "킬로미터"),
      ])
  }

  @Test func aUnitPerAnotherTakesTheDenominatorsPerPattern() {
    #expect(written("5", options(unit: "liter-per-kilometer")) == "5 L/km")
    #expect(written("5", options(unit: "megabyte-per-second")) == "5 MB/s")
  }

  @Test func aDenominatorWithoutAPerPatternTakesTheCompoundPattern() {
    #expect(written("5", options(unit: "gallon-per-acre", display: .long)) == "5 gallons per acre")
  }

  @Test func percentIsAUnit() {
    #expect(written("50", options(unit: "percent")) == "50%")
  }
}
