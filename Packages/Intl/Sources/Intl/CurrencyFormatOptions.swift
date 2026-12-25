/// The slots of an Intl.NumberFormat of the currency style: [[Currency]],
/// [[CurrencyDisplay]], and [[CurrencySign]].
public struct CurrencyFormatOptions: Hashable, Sendable {
  /// The ISO 4217 code, in uppercase.
  public var code: String
  public var display: CurrencyDisplay
  public var sign: CurrencySign

  public init(code: String, display: CurrencyDisplay, sign: CurrencySign) {
    self.code = code
    self.display = display
    self.sign = sign
  }
}

/// How the currency is written: Intl.NumberFormat's `currencyDisplay`
/// option, each raw value the option's.
public enum CurrencyDisplay: String, Hashable, Sendable, CaseIterable {
  /// The ISO 4217 code, such as `USD`.
  case code
  /// The currency's name beside the number, such as `US dollars`.
  case name
  /// The narrow symbol, such as `$`.
  case narrowSymbol
  /// The locale's symbol, such as `US$`.
  case symbol
}

/// Which pattern a negative amount takes: Intl.NumberFormat's
/// `currencySign` option, each raw value the option's.
public enum CurrencySign: String, Hashable, Sendable, CaseIterable {
  /// The locale's accounting pattern, which may put negative amounts in
  /// parentheses.
  case accounting
  case standard
}
