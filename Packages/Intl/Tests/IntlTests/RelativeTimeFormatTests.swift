import Intl
import Testing

@Suite struct RelativeTimeFormatTests {
  static func format(
    _ number: String, _ unit: RelativeTimeUnit, locale: String = "en",
    style: RelativeTimeFormatStyle = .long, numeric: RelativeTimeFormatNumeric = .always
  ) -> String {
    let format = RelativeTimeFormat(
      locale: locale, numberingSystem: "latn", style: style, numeric: numeric)
    guard let value = DecimalValue(parsing: number) else { return "" }
    let written = number == "-0" ? "0" : number
    return format.parts(of: value, written: written, unit: unit).map(\.value).joined()
  }

  @Test(arguments: [
    ("1", "in 1 day"),
    ("2", "in 2 days"),
    ("0", "in 0 days"),
    ("-0", "0 days ago"),
    ("-1", "1 day ago"),
    ("-1.5", "1.5 days ago"),
    ("1234.5", "in 1,234.5 days"),
  ])
  func englishDaysAlways(number: String, expected: String) {
    #expect(Self.format(number, .day) == expected)
  }

  @Test(arguments: [
    ("-1", "yesterday"),
    ("0", "today"),
    ("-0", "today"),
    ("1", "tomorrow"),
    ("2", "in 2 days"),
  ])
  func englishDaysAuto(number: String, expected: String) {
    #expect(Self.format(number, .day, numeric: .auto) == expected)
  }

  @Test func shortAndNarrowStyles() {
    #expect(Self.format("3", .month, style: .short) == "in 3 mo.")
    #expect(Self.format("-3", .hour, style: .narrow) == "3h ago")
  }

  @Test(arguments: [
    ("1", "za 1 rok"),
    ("2", "za 2 lata"),
    ("5", "za 5 lat"),
    ("-2", "2 lata temu"),
  ])
  func polishYearsTakeTheirPluralForms(number: String, expected: String) {
    #expect(Self.format(number, .year, locale: "pl-PL") == expected)
  }

  @Test func theNumberPartsCarryTheUnit() {
    let format = RelativeTimeFormat(
      locale: "en", numberingSystem: "latn", style: .long, numeric: .always)
    let parts = format.parts(of: DecimalValue(parsing: "1000")!, written: "1000", unit: .second)
    #expect(
      parts == [
        RelativeTimeFormatPart(type: .literal, value: "in ", unit: nil),
        RelativeTimeFormatPart(type: .integer, value: "1", unit: .second),
        RelativeTimeFormatPart(type: .group, value: ",", unit: .second),
        RelativeTimeFormatPart(type: .integer, value: "000", unit: .second),
        RelativeTimeFormatPart(type: .literal, value: " seconds", unit: nil),
      ])
  }

  @Test(arguments: [
    ("seconds", RelativeTimeUnit.second),
    ("day", .day),
    ("quarters", .quarter),
  ])
  func singularUnits(name: String, unit: RelativeTimeUnit) {
    #expect(RelativeTimeUnit(singularOrPlural: name) == unit)
  }

  @Test func anUnknownUnitIsNil() {
    #expect(RelativeTimeUnit(singularOrPlural: "decade") == nil)
    #expect(RelativeTimeUnit(singularOrPlural: "Day") == nil)
  }
}
