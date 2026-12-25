/// RegionPreference ( locale ): the region whose data a locale takes, from
/// its region subtag, its `sd` keyword's region, its likely region, or
/// `001`, and the region its `rg` keyword names to override it.
///
/// Intl Locale Info: <https://tc39.es/proposal-intl-locale-info/#sec-region-preference>
struct RegionPreference {
  var region: String
  var regionOverride: String?

  init(_ tag: LanguageTag) {
    region =
      tag.identifier.region ?? Self.subdivisionRegion(tag, key: "sd")
      ?? tag.identifier.addingLikelySubtags.region ?? "001"
    regionOverride = Self.subdivisionRegion(tag, key: "rg")
  }

  /// The override if the data has it, else the region.
  func lookupRegion<Value>(in data: [String: Value]) -> String {
    if let regionOverride, data[regionOverride] != nil { return regionOverride }
    return region
  }

  /// CanonicalUnicodeSubdivision: the canonical region a keyword's
  /// `unicode_subdivision_id` starts with, or nil.
  static func subdivisionRegion(_ tag: LanguageTag, key: String) -> String? {
    guard let subdivision = tag.keywordValue(key) else { return nil }
    let characters = Array(subdivision)
    let regionLength = characters.prefix(2).allSatisfy(\.isLetter) ? 2 : 3
    let suffixLength = characters.count - regionLength
    guard (1...4).contains(suffixLength),
      characters.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }),
      regionLength == 2 || characters.prefix(3).allSatisfy(\.isNumber)
    else { return nil }
    let region = String(characters.prefix(regionLength))
    return LanguageTag(parsing: "und-" + region)?.canonicalized.identifier.region
  }
}
