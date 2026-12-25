/// The symbols a locale writes numbers with in one numbering system, from
/// CLDR's `symbols-numberSystem-*` data.
public struct NumberSymbols: Hashable, Sendable {
  public let decimal: String
  public let group: String
  public let percentSign: String
  public let plusSign: String
  public let minusSign: String
  public let exponential: String
  public let infinity: String
  public let nan: String
  public let approximatelySign: String

  /// The symbols in the order `number-formats.txt` writes them, or nil for
  /// another count.
  init?(_ fields: ArraySlice<String>) {
    guard fields.count == 9 else { return nil }
    let values = Array(fields)
    decimal = values[0]
    group = values[1]
    percentSign = values[2]
    plusSign = values[3]
    minusSign = values[4]
    exponential = values[5]
    infinity = values[6]
    nan = values[7]
    approximatelySign = values[8]
  }
}
