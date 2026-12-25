/// The resolved slots of an Intl.Collator that decide how it compares.
public struct CollatorOptions: Hashable, Sendable {
  /// The data locale, without a Unicode extension.
  public var locale: String
  public var usage: CollatorUsage
  public var sensitivity: CollatorSensitivity
  public var ignorePunctuation: Bool
  public var numeric: Bool
  public var caseFirst: CollatorCaseFirst
  /// A collation type, or `default` for the locale's own.
  public var collation: String

  public init(
    locale: String, usage: CollatorUsage, sensitivity: CollatorSensitivity,
    ignorePunctuation: Bool, numeric: Bool, caseFirst: CollatorCaseFirst, collation: String
  ) {
    self.locale = locale
    self.usage = usage
    self.sensitivity = sensitivity
    self.ignorePunctuation = ignorePunctuation
    self.numeric = numeric
    self.caseFirst = caseFirst
    self.collation = collation
  }
}
