import Intl
import Testing

@Suite struct SupportedValuesTests {
  @Test(arguments: [
    SupportedValues.calendars, SupportedValues.collations, SupportedValues.currencies,
    SupportedValues.numberingSystems, SupportedValues.units,
  ])
  func listsAreSortedWithoutDuplicates(list: [String]) {
    #expect(!list.isEmpty)
    #expect(list == list.sorted())
    #expect(Set(list).count == list.count)
  }

  @Test func currenciesAreUppercaseCodes() {
    #expect(SupportedValues.currencies.contains("USD"))
    #expect(SupportedValues.currencies.allSatisfy { $0.count == 3 && $0 == $0.uppercased() })
  }

  @Test func numberingSystemsHaveTenDigits() {
    #expect(NumberingSystems.digits(of: "arab") == Array("٠١٢٣٤٥٦٧٨٩"))
    #expect(NumberingSystems.digits(of: "latn") == Array("0123456789"))
    #expect(NumberingSystems.digits(of: "roman") == nil)
    #expect(SupportedValues.numberingSystems.contains("hanidec"))
  }
}
