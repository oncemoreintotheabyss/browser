import Foundation

/// Intl.Segmenter's segmentation: a string split into its grapheme
/// clusters, words, or sentences, as UAX 29 says, over Swift's grapheme
/// breaking and Core Foundation's string tokenizer for the locale.
///
/// ECMA-402 section 19: <https://tc39.es/ecma402/#segmenter-objects>
public struct Segmenter: Sendable {
  /// The data locale, without a Unicode extension.
  public let locale: String
  public let granularity: SegmenterGranularity

  public init(locale: String, granularity: SegmenterGranularity) {
    self.locale = locale
    self.granularity = granularity
  }

  /// The segments of a string given as UTF-16 code units, in order, each
  /// starting where the one before it ends, from 0 to the string's length.
  /// A lone surrogate is a segment of its own.
  public func segments(of text: [UInt16]) -> [Segment] {
    guard !text.isEmpty else { return [] }
    switch granularity {
    case .grapheme: return graphemeSegments(of: text)
    case .sentence: return tokenizedSegments(of: text, unit: kCFStringTokenizerUnitSentence)
    case .word: return tokenizedSegments(of: text, unit: kCFStringTokenizerUnitWordBoundary)
    }
  }

  /// Swift's extended grapheme clusters. Decoding replaces a lone surrogate
  /// with U+FFFD, one code unit for one, so the offsets stay the string's.
  private func graphemeSegments(of text: [UInt16]) -> [Segment] {
    let string = String(decoding: text, as: UTF16.self)
    var segments: [Segment] = []
    var start = 0
    for character in string {
      let end = start + character.utf16.count
      segments.append(Segment(start: start, end: end, isWordLike: false))
      start = end
    }
    return segments
  }

  /// The tokenizer's tokens, with any text between or after them as
  /// segments of their own, so that the segments cover the string.
  private func tokenizedSegments(of text: [UInt16], unit: CFOptionFlags) -> [Segment] {
    let string = CFStringCreateWithCharacters(nil, text, text.count)
    let tokenizer = CFStringTokenizerCreate(
      nil, string, CFRange(location: 0, length: text.count), unit,
      Locale(identifier: locale) as CFLocale)
    var boundaries: [Int] = [0]
    while CFStringTokenizerAdvanceToNextToken(tokenizer) != [] {
      let range = CFStringTokenizerGetCurrentTokenRange(tokenizer)
      boundaries.append(range.location)
      boundaries.append(range.location + range.length)
    }
    boundaries.append(text.count)
    var segments: [Segment] = []
    for (start, end) in zip(boundaries, boundaries.dropFirst()) where start < end {
      let isWordLike = granularity == .word && Self.isWordLike(text[start..<end])
      segments.append(Segment(start: start, end: end, isWordLike: isWordLike))
    }
    return segments
  }

  /// Whether a word segment is a word, as ICU's rule status says: it holds
  /// a letter or a number, rather than only spaces, punctuation, or
  /// symbols.
  static func isWordLike(_ units: ArraySlice<UInt16>) -> Bool {
    String(decoding: units, as: UTF16.self).unicodeScalars.contains { scalar in
      switch scalar.properties.generalCategory {
      case .decimalNumber, .letterNumber, .lowercaseLetter, .modifierLetter, .otherLetter,
        .otherNumber, .titlecaseLetter, .uppercaseLetter:
        true
      default: false
      }
    }
  }
}

/// What Intl.Segmenter splits a string into: its `granularity` option, each
/// raw value the option's.
public enum SegmenterGranularity: String, Hashable, Sendable, CaseIterable {
  /// User-perceived characters.
  case grapheme
  case sentence
  case word
}

/// One segment of a string, by UTF-16 offsets: from `start` up to `end`.
public struct Segment: Hashable, Sendable {
  public let start: Int
  public let end: Int
  /// Whether a word segment is a word rather than spaces or punctuation;
  /// false for the other granularities.
  public let isWordLike: Bool

  public init(start: Int, end: Int, isWordLike: Bool) {
    self.start = start
    self.end = end
    self.isWordLike = isWordLike
  }
}
