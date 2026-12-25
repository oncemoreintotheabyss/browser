/// CurrencyDigits ( currency ): the minor units ISO 4217 gives a currency,
/// the digits after its decimal separator, and 2 for a code the list does
/// not give a number for.
///
/// ECMA-402 section 16.5.1: <https://tc39.es/ecma402/#sec-currencydigits>
public func currencyDigits(_ currency: String) -> Int {
  CurrencyDigitData.standard.digits[currency.uppercased()] ?? 2
}

/// ISO 4217's minor units, read once from `currency-digits.txt`.
struct CurrencyDigitData: Sendable {
  static let standard = CurrencyDigitData()

  let digits: [String: Int]

  private init() {
    var digits: [String: Int] = [:]
    for record in LocaleDataResource.records(named: "currency-digits") where record.count == 2 {
      digits[record[0]] = Int(record[1])
    }
    self.digits = digits
  }
}
