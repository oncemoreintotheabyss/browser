import Foundation

/// The CLDR data files in `Resources/`, which `script/generate-locale-data`
/// writes from CLDR's JSON release.
enum LocaleDataResource {
  /// The data lines of a resource, each split at spaces. Comment lines start
  /// with `#`.
  static func records(named name: String) -> [[String]] {
    guard let url = Bundle.module.url(forResource: name, withExtension: "txt"),
      let text = try? String(contentsOf: url, encoding: .utf8)
    else {
      preconditionFailure("Intl's resource \(name).txt is missing from its bundle.")
    }
    return text.split(separator: "\n").compactMap { line in
      line.hasPrefix("#") ? nil : line.split(separator: " ").map(String.init)
    }
  }

  /// A resource of `from to` lines as a dictionary.
  static func pairs(named name: String) -> [String: String] {
    var pairs: [String: String] = [:]
    for record in records(named: name) where record.count == 2 {
      pairs[record[0]] = record[1]
    }
    return pairs
  }

  /// A resource of `from to` lines whose subtags form language identifiers,
  /// leaving out the lines where either side is not one, which no
  /// structurally valid tag could match.
  static func identifierPairs(named name: String) -> [String: LanguageIdentifier] {
    var pairs: [String: LanguageIdentifier] = [:]
    for (source, target) in self.pairs(named: name) {
      if let replacement = LanguageIdentifier(subtags: target),
        LanguageIdentifier(subtags: source) != nil
      {
        pairs[source] = replacement
      }
    }
    return pairs
  }
}

extension LanguageIdentifier {
  /// The identifier a lowercase string of subtags is on its own, with no
  /// extensions or private use, or nil.
  init?(subtags: String) {
    guard let tag = LanguageTag(parsing: subtags), tag == LanguageTag(identifier: tag.identifier)
    else { return nil }
    self = tag.identifier
  }
}
