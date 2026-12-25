import Foundation

/// The CLDR data files in `Resources/`, which `script/generate-locale-data`
/// writes from CLDR's JSON release.
enum LocaleDataResource {
  /// The data lines of a resource, each split at spaces. Comment lines start
  /// with `#`.
  static func records(named name: String) -> [[String]] {
    lines(named: name).map { $0.split(separator: " ").map(String.init) }
  }

  /// The data lines of a resource, each split at its first spaces into at
  /// most `fieldCount` fields, so that the last field keeps its spaces.
  static func records(named name: String, fieldCount: Int) -> [[String]] {
    lines(named: name).map { line in
      line.split(separator: " ", maxSplits: fieldCount - 1).map(String.init)
    }
  }

  /// The lines of a resource that are not comments.
  private static func lines(named name: String) -> [Substring] {
    guard let url = Bundle.module.url(forResource: name, withExtension: "txt"),
      let text = try? String(contentsOf: url, encoding: .utf8)
    else {
      preconditionFailure("Intl's resource \(name).txt is missing from its bundle.")
    }
    return text.split(separator: "\n").filter { !$0.hasPrefix("#") }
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
