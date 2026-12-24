/// CLDR's alias data, as UTS 35's Annex C applies it, read once from the
/// package's resources. Every key and value is in lowercase.
struct AliasData: Sendable {
  static let standard = AliasData()

  /// languageAlias, keyed by its type: a language (`und` for any) with any
  /// of a script, a region, and variants, such as `sgn-gr` or `und-aaland`.
  let languages: [String: LanguageIdentifier]
  let scripts: [String: String]
  /// territoryAlias: one replacement, or several to choose from by the
  /// likely region of the language and script.
  let regions: [String: [String]]
  let variants: [String: String]
  /// subdivisionAlias: the first of its replacements.
  let subdivisions: [String: String]
  /// likelySubtags, keyed by `language`, `language-script`,
  /// `language-region`, or `und-script`.
  let likelySubtags: [String: LanguageIdentifier]
  /// The BCP 47 data's aliases of keys' values, keyed by
  /// `singleton key value`, such as `u ca islamicc`.
  let extensionValues: [String: String]

  private init() {
    languages = LocaleDataResource.identifierPairs(named: "language-aliases")
    scripts = LocaleDataResource.pairs(named: "script-aliases")
    var regions: [String: [String]] = [:]
    for record in LocaleDataResource.records(named: "region-aliases") where record.count > 1 {
      regions[record[0]] = Array(record.dropFirst())
    }
    self.regions = regions
    variants = LocaleDataResource.pairs(named: "variant-aliases")
    var subdivisions: [String: String] = [:]
    for record in LocaleDataResource.records(named: "subdivision-aliases") where record.count > 1 {
      subdivisions[record[0]] = record[1]
    }
    self.subdivisions = subdivisions
    likelySubtags = LocaleDataResource.identifierPairs(named: "likely-subtags")
    var extensionValues: [String: String] = [:]
    for record in LocaleDataResource.records(named: "extension-value-aliases")
    where record.count == 4 {
      extensionValues[record[0..<3].joined(separator: " ")] = record[3]
    }
    self.extensionValues = extensionValues
  }
}
