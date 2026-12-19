import Infra

/// Matching the language ranges of `:lang()` against an element's content
/// language: Selectors Level 4, section 7.2, which uses the extended
/// filtering of RFC 4647, section 3.3.2, without regard to ASCII case.
@usableFromInline
enum LanguageRange {
  /// Whether any of the ranges matches the language tag. An empty tag is a
  /// language that is not known.
  @usableFromInline
  static func anyMatches(_ ranges: [String], tag: String) -> Bool {
    let tagSubtags = subtags(of: tag)
    return ranges.contains { matches($0, tagSubtags: tagSubtags) }
  }

  /// Extended filtering of one range against a tag's subtags.
  private static func matches(_ range: String, tagSubtags: [Substring]) -> Bool {
    // The empty range matches only a language that is not known, and
    // nothing else matches that, not even `*`.
    guard !range.isEmpty, !tagSubtags.isEmpty else { return range.isEmpty && tagSubtags.isEmpty }
    let rangeSubtags = subtags(of: range)
    guard rangeSubtags.allSatisfy(isWellFormed), tagSubtags.allSatisfy(isWellFormed) else {
      return false
    }
    // The first subtags have to match, unless the range's is a wildcard.
    guard rangeSubtags[0] == "*" || rangeSubtags[0] == tagSubtags[0] else { return false }

    var tagIndex = 1
    for rangeSubtag in rangeSubtags.dropFirst() where rangeSubtag != "*" {
      // Skip subtags of the tag until one matches. A singleton (the `x` of
      // `en-x-private`) may not be skipped.
      while true {
        guard tagIndex < tagSubtags.count else { return false }
        let tagSubtag = tagSubtags[tagIndex]
        tagIndex += 1
        if tagSubtag == rangeSubtag {
          break
        }
        guard tagSubtag.utf8.count > 1 else { return false }
      }
    }
    return true
  }

  /// The parts of a tag or range between hyphens, in ASCII lowercase.
  private static func subtags(of tag: String) -> [Substring] {
    tag.isEmpty ? [] : tag.asciiLowercased().split(separator: "-", omittingEmptySubsequences: false)
  }

  /// Whether a subtag could be part of a well-formed language tag or range:
  /// one to eight ASCII letters and digits, or the wildcard. Anything else,
  /// such as a non-ASCII letter, makes the tag or range match nothing.
  private static func isWellFormed(_ subtag: Substring) -> Bool {
    if subtag == "*" {
      return true
    }
    let isAlphanumeric = subtag.utf8.allSatisfy {
      ($0 >= 0x30 && $0 <= 0x39) || ($0 >= 0x61 && $0 <= 0x7A)
    }
    return isAlphanumeric && (1...8).contains(subtag.utf8.count)
  }
}
