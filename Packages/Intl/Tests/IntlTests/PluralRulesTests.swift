import Intl
import Testing

@Suite struct PluralRulesTests {
  @Test(arguments: [
    ("1", "1", "", 0),
    ("1.50", "1", "50", 0),
    ("0.001", "0", "001", 0),
    ("1200", "1200", "", 0),
    ("007.0", "7", "0", 0),
    ("1.2c3", "1", "2", 3),
  ])
  func readsTheDigitsOfAFormattedNumber(
    formatted: String, integerDigits: String, fractionDigits: String, exponent: Int
  ) throws {
    let operands = try #require(PluralOperands(formatted: formatted))
    #expect(operands.integerDigits == integerDigits)
    #expect(operands.fractionDigits == fractionDigits)
    #expect(operands.exponent == exponent)
  }

  @Test(arguments: ["", "1.", ".5", "1-2", "abc"])
  func rejectsWhatIsNotANumber(formatted: String) {
    #expect(PluralOperands(formatted: formatted) == nil)
  }

  @Test(arguments: [
    ("en", PluralRuleType.cardinal, "1", "one"),
    ("en", .cardinal, "1.0", "other"),
    ("en", .cardinal, "2", "other"),
    ("en-GB", .cardinal, "1", "one"),
    ("en", .ordinal, "1", "one"),
    ("en", .ordinal, "22", "two"),
    ("en", .ordinal, "13", "other"),
    ("en", .ordinal, "103", "few"),
    ("ar", .cardinal, "0", "zero"),
    ("ar", .cardinal, "105", "few"),
    ("ar", .cardinal, "111", "many"),
    ("ru", .cardinal, "21", "one"),
    ("ru", .cardinal, "22", "few"),
    ("ru", .cardinal, "25", "many"),
    ("ru", .cardinal, "1.5", "other"),
    ("fr", .cardinal, "1.5", "one"),
    ("fr", .cardinal, "1000000", "many"),
    ("pt-PT", .cardinal, "0", "other"),
    ("pt", .cardinal, "0", "one"),
    ("cy", .ordinal, "8", "zero"),
    ("xx", .cardinal, "1", "other"),
  ])
  func selectsTheCategory(locale: String, type: PluralRuleType, formatted: String, category: String)
    throws
  {
    let operands = try #require(PluralOperands(formatted: formatted))
    #expect(PluralRules.select(locale: locale, type: type, operands: operands) == category)
  }

  @Test(arguments: [
    ("en", PluralRuleType.cardinal, ["one", "other"]),
    ("en", .ordinal, ["few", "one", "other", "two"]),
    ("ar", .cardinal, ["few", "many", "one", "other", "two", "zero"]),
    ("xx", .cardinal, ["other"]),
  ])
  func listsTheCategories(locale: String, type: PluralRuleType, categories: [String]) {
    #expect(PluralRules.categories(locale: locale, type: type).sorted() == categories)
  }

  @Test func listsTheLocalesWithRules() {
    #expect(PluralRules.locales.contains("pt-PT"))
    #expect(PluralRules.locales.contains("en"))
  }
}
