import CoreFoundation

/// Where words start and end inside runs of Thai, Lao, Khmer, Myanmar, and
/// the other scripts of line breaking class SA, which do not separate
/// words with spaces. UAX #14: "Line breaking opportunities within SA
/// runs require morphological analysis"; CSS Text 3 §5.5 asks for it, or
/// for a break between every pair of letters when the UA cannot.
///
/// The analysis is CoreFoundation's word tokenizer
/// (`CFStringTokenizerCreate` with `kCFStringTokenizerUnitWord`, public
/// in `CFStringTokenizer.h`), which uses the system's dictionaries for
/// these scripts.
enum DictionaryWordBreaks {
  /// The indices of the scalars, inside SA runs and not at their edges, at
  /// which a word starts or ends.
  ///
  /// - Parameters:
  ///   - scalars: The text.
  ///   - offsets: The UTF-16 offset of each scalar, and the text's length.
  ///   - codeUnits: The text as UTF-16.
  static func boundaries(
    in scalars: [Unicode.Scalar], offsets: [Int], codeUnits: [UInt16]
  ) -> Set<Int> {
    var boundaries: Set<Int> = []
    var start = 0
    while start < scalars.count {
      guard scalars[start].lineBreakClass == .complexContext else {
        start += 1
        continue
      }
      var end = start
      while end < scalars.count, scalars[end].lineBreakClass == .complexContext {
        end += 1
      }
      let run = offsets[start]..<offsets[end]
      let scalarIndices = Dictionary(
        uniqueKeysWithValues: ((start + 1)..<end).map { (offsets[$0] - run.lowerBound, $0) })
      for offset in wordBoundaries(in: Array(codeUnits[run])) {
        if let index = scalarIndices[offset] {
          boundaries.insert(index)
        }
      }
      start = end
    }
    return boundaries
  }

  /// The UTF-16 offsets at which the tokenizer's words start and end.
  private static func wordBoundaries(in codeUnits: [UInt16]) -> Set<Int> {
    let string = String(decoding: codeUnits, as: UTF16.self) as CFString
    let whole = CFRange(location: 0, length: CFStringGetLength(string))
    let tokenizer = CFStringTokenizerCreate(
      nil, string, whole, CFOptionFlags(kCFStringTokenizerUnitWord), nil)
    var offsets: Set<Int> = []
    while !CFStringTokenizerAdvanceToNextToken(tokenizer).isEmpty {
      let token = CFStringTokenizerGetCurrentTokenRange(tokenizer)
      offsets.insert(token.location)
      offsets.insert(token.location + token.length)
    }
    return offsets
  }
}
