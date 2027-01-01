import CoreFoundation

/// Where words are in text, for selecting a word or capitalizing each: CoreFoundation's word
/// tokenizer (`kCFStringTokenizerUnitWord`, public in
/// `CFStringTokenizer.h`), which follows UAX #29's word boundaries and
/// finds words in Thai, Lao, Khmer, Myanmar, Chinese, and Japanese with the
/// system's dictionaries, as `DictionaryWordBreaks` does for line breaking.
public enum WordBoundaries {
  /// The UTF-16 ranges of the words in `text`, in order, without the white space and punctuation
  /// between them.
  ///
  /// These are words by Unicode's default rules (UAX #29), where `in·hèrn` and `foo_bar` are one
  /// word each. Selecting one takes CoreFoundation's smaller words, which divide them.
  public static func words(in text: String) -> [Range<Int>] {
    let codeUnits = Array(text.utf16)
    let tokenizer = tokenizer(for: text, unit: kCFStringTokenizerUnitWordBoundary)
    var words: [Range<Int>] = []
    while !CFStringTokenizerAdvanceToNextToken(tokenizer).isEmpty {
      let token = currentToken(of: tokenizer)
      if holdsALetterOrNumber(codeUnits[token]) { words.append(token) }
    }
    return words
  }

  /// The UTF-16 range of the word that holds the code unit at `offset` in
  /// `text`, or the one just before `offset` when the code unit at it is in
  /// no word (`offset` is the end of a word). Outside words: the run of
  /// white space around `offset`, or the one character there. Empty only
  /// for empty text.
  public static func word(at offset: Int, in text: String) -> Range<Int> {
    let codeUnits = Array(text.utf16)
    guard !codeUnits.isEmpty else { return 0..<0 }
    let clamped = min(max(offset, 0), codeUnits.count)
    let tokenizer = tokenizer(for: text, unit: kCFStringTokenizerUnitWord)
    for candidate in [clamped, clamped - 1] where codeUnits.indices.contains(candidate) {
      if !CFStringTokenizerGoToTokenAtIndex(tokenizer, candidate).isEmpty {
        return currentToken(of: tokenizer)
      }
    }
    let index = min(clamped, codeUnits.count - 1)
    return whiteSpace(around: index, in: codeUnits) ?? character(at: index, in: text)
  }

  private static func tokenizer(for text: String, unit: CFOptionFlags) -> CFStringTokenizer {
    CFStringTokenizerCreate(
      nil, text as CFString, CFRange(location: 0, length: text.utf16.count),
      unit, nil)
  }

  private static func holdsALetterOrNumber(_ codeUnits: ArraySlice<UInt16>) -> Bool {
    String(decoding: codeUnits, as: UTF16.self).unicodeScalars.contains {
      $0.properties.isAlphabetic || $0.properties.numericType != nil
    }
  }

  private static func currentToken(of tokenizer: CFStringTokenizer) -> Range<Int> {
    let token = CFStringTokenizerGetCurrentTokenRange(tokenizer)
    return token.location..<(token.location + token.length)
  }

  /// The run of white space that holds `index`, or nil when the code unit
  /// there is not white space.
  private static func whiteSpace(around index: Int, in codeUnits: [UInt16]) -> Range<Int>? {
    let isWhiteSpace = { (unit: UInt16) in
      Unicode.Scalar(unit).map(\.properties.isWhitespace) ?? false
    }
    guard isWhiteSpace(codeUnits[index]) else { return nil }
    var lower = index
    while lower > 0, isWhiteSpace(codeUnits[lower - 1]) {
      lower -= 1
    }
    var upper = index + 1
    while upper < codeUnits.count, isWhiteSpace(codeUnits[upper]) {
      upper += 1
    }
    return lower..<upper
  }

  /// The UTF-16 range of the grapheme cluster that holds `index`.
  private static func character(at index: Int, in text: String) -> Range<Int> {
    var start = 0
    for character in text {
      let end = start + character.utf16.count
      if index < end { return start..<end }
      start = end
    }
    return index..<(index + 1)
  }
}
