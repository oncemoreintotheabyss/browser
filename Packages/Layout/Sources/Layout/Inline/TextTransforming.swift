import StyleOutput
import Typesetting

/// `text-transform` across one inline formatting context.
///
/// [CSS Text 4, section 2.1.2](https://drafts.csswg.org/css-text-4/#text-transform-order):
/// text transformation happens "after § 4.3.1 Phase I: Collapsing and Transformation but before
/// § 4.3.2 Phase II: Trimming and Positioning", first the case, then `full-width`, then
/// `full-size-kana`.
///
/// Case mappings are Unicode's full ones, without the tailorings some languages have: Layout is
/// not told the text's language. `math-auto` changes nothing yet.
struct TextTransforming {
  /// The untransformed text since the last white space, whatever its own style, so that a word
  /// that starts in one text node goes on in the next. Only its end is kept: no more of it can
  /// matter.
  private var wordSoFar = String.UnicodeScalarView()

  private static let longestWordKept = 64

  /// `text` as `transform` shows it, still saying where in the text node each part came from.
  mutating func apply(_ transform: TextTransform, to text: SourcedText) -> SourcedText {
    defer { remember(text.scalars) }
    guard transform != .none, !text.isEmpty else { return text }
    var result = text
    switch transform.letterCase {
    case .capitalize: result = capitalized(text)
    case .lowercase: result = lowercased(text)
    case .uppercase: result = text.mapped { scalar, _ in scalar.properties.uppercaseMapping }
    case nil: break
    }
    if transform.isFullWidth {
      result = result.mapped { scalar, _ in String(FullWidthForm.of(scalar)) }
    }
    if transform.isFullSizeKana {
      result = result.mapped { scalar, _ in String(FullSizeKana.of(scalar)) }
    }
    return result
  }

  /// Records content that is not text, such as an atomic inline: no word goes on past it.
  mutating func passContent() {
    wordSoFar = String.UnicodeScalarView()
  }

  private mutating func remember(_ scalars: String.UnicodeScalarView) {
    let tail = scalars.suffix(Self.longestWordKept)
    let lastWhiteSpace = tail.lastIndex { $0.properties.isWhitespace }
    if let lastWhiteSpace {
      wordSoFar = String.UnicodeScalarView(tail[tail.index(after: lastWhiteSpace)...])
    } else {
      wordSoFar.append(contentsOf: tail)
      wordSoFar = String.UnicodeScalarView(wordSoFar.suffix(Self.longestWordKept))
    }
  }

  /// "Puts the first typographic letter unit of each word, if lowercase, in titlecase; other
  /// characters are unaffected", a letter unit being one of Unicode's letters or numbers.
  private func capitalized(_ text: SourcedText) -> SourcedText {
    let context = Array(wordSoFar)
    let scalars = context + Array(text.scalars)
    var initials: Set<Int> = []
    var indexOfUnit: [Int: Int] = [:]
    var unit = 0
    for (index, scalar) in scalars.enumerated() {
      indexOfUnit[unit] = index
      unit += scalar.utf16.count
    }
    indexOfUnit[unit] = scalars.count
    for word in WordBoundaries.words(in: String(String.UnicodeScalarView(scalars))) {
      guard let start = indexOfUnit[word.lowerBound], let end = indexOfUnit[word.upperBound]
      else { continue }
      if let initial = scalars[start..<end].firstIndex(where: Self.isLetterUnit) {
        initials.insert(initial - context.count)
      }
    }
    return text.mapped { scalar, index in
      initials.contains(index) ? scalar.properties.titlecaseMapping : String(scalar)
    }
  }

  private static func isLetterUnit(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.properties.generalCategory {
    case .decimalNumber, .letterNumber, .lowercaseLetter, .modifierLetter, .otherLetter,
      .otherNumber, .titlecaseLetter, .uppercaseLetter:
      true
    default: false
    }
  }

  /// Lowercase, with the one mapping of Unicode's `SpecialCasing.txt` that depends on the text
  /// around a letter and not on its language: a sigma that ends a word is a final sigma.
  private func lowercased(_ text: SourcedText) -> SourcedText {
    let context = Array(wordSoFar)
    let scalars = context + Array(text.scalars)
    return text.mapped { scalar, index in
      guard scalar == Self.capitalSigma else { return scalar.properties.lowercaseMapping }
      return Self.isFinal(at: context.count + index, in: scalars) ? "ς" : "σ"
    }
  }

  private static let capitalSigma: Unicode.Scalar = "Σ"

  /// Unicode's `Final_Sigma`: a cased letter before it and none after it, case-ignorable
  /// characters between them aside (The Unicode Standard, table 3-17).
  private static func isFinal(at index: Int, in scalars: [Unicode.Scalar]) -> Bool {
    let before = scalars[..<index].last { !$0.properties.isCaseIgnorable }
    let after = scalars[(index + 1)...].first { !$0.properties.isCaseIgnorable }
    return before?.properties.isCased == true && after?.properties.isCased != true
  }
}
