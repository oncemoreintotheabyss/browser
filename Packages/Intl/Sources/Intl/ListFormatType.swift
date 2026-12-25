/// What a list's items are joined as: Intl.ListFormat's `type` option.
public enum ListFormatType: String, Hashable, Sendable, CaseIterable {
  /// "A, B, and C".
  case conjunction
  /// "A, B, or C".
  case disjunction
  /// "A, B, C", a list of measurements.
  case unit

  /// The name CLDR's list patterns give the type.
  var patternName: String {
    switch self {
    case .conjunction: "standard"
    case .disjunction: "or"
    case .unit: "unit"
    }
  }
}
