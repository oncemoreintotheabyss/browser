/// A CLDR number pattern such as `#,##0.###` or `#,##0%`: the text around
/// the number for each sign, and the sizes of its digit groups.
///
/// UTS 35 part 3, Number Patterns: <https://www.unicode.org/reports/tr35/tr35-numbers.html#Number_Patterns>
public struct NumberPattern: Hashable, Sendable {
  /// A piece of the text before or after the number.
  public enum AffixPart: Hashable, Sendable {
    case literal(String)
    case minusSign
    case percentSign
    case plusSign
  }

  /// The text before and after the number.
  public struct Affixes: Hashable, Sendable {
    public let prefix: [AffixPart]
    public let suffix: [AffixPart]

    public init(prefix: [AffixPart], suffix: [AffixPart]) {
      self.prefix = prefix
      self.suffix = suffix
    }

    /// The affixes with each minus sign made a plus sign.
    var withPlusSign: Affixes {
      let swap = { (part: AffixPart) in part == .minusSign ? AffixPart.plusSign : part }
      return Affixes(prefix: prefix.map(swap), suffix: suffix.map(swap))
    }
  }

  /// The affixes of a number written without a sign.
  public let positive: Affixes
  /// The affixes of a negative number: the pattern's own, or a minus sign
  /// before the positive ones.
  public let negative: Affixes
  /// The digits in the group nearest the decimal separator; 0 for a pattern
  /// that does not group.
  public let primaryGroupingSize: Int
  /// The digits in each group further from the decimal separator.
  public let secondaryGroupingSize: Int

  /// The affixes of a number written with a plus sign: the negative ones,
  /// with a plus sign for the minus sign.
  public var plus: Affixes { negative.withPlusSign }

  public init(parsing pattern: String) {
    let subpatterns = Self.split(pattern)
    let positive = Self.parts(of: subpatterns.positive)
    self.positive = positive.affixes
    if let negativePattern = subpatterns.negative {
      negative = Self.parts(of: negativePattern).affixes
    } else {
      negative = Affixes(
        prefix: [.minusSign] + positive.affixes.prefix, suffix: positive.affixes.suffix)
    }
    let integer = positive.number.prefix { $0 != "." }
    let groups = integer.split(separator: ",", omittingEmptySubsequences: false).map(\.count)
    primaryGroupingSize = groups.count > 1 ? groups[groups.count - 1] : 0
    secondaryGroupingSize = groups.count > 2 ? groups[groups.count - 2] : primaryGroupingSize
  }

  /// The pattern's positive subpattern and its negative one, split at the
  /// first `;` outside quotes.
  private static func split(_ pattern: String) -> (positive: Substring, negative: Substring?) {
    var quoted = false
    for index in pattern.indices {
      switch pattern[index] {
      case "'": quoted.toggle()
      case ";" where !quoted:
        return (pattern[..<index], pattern[pattern.index(after: index)...])
      default: continue
      }
    }
    return (pattern[...], nil)
  }

  /// A subpattern's affixes and the number between them.
  private static func parts(of subpattern: Substring) -> (affixes: Affixes, number: Substring) {
    let numberCharacters: Set<Character> = [
      "#", "0", ",", ".", "1", "2", "3", "4", "5", "6", "7", "8", "9",
    ]
    var quoted = false
    var start = subpattern.endIndex
    for index in subpattern.indices {
      if subpattern[index] == "'" { quoted.toggle() }
      if !quoted, numberCharacters.contains(subpattern[index]) {
        start = index
        break
      }
    }
    let end =
      subpattern[start...].firstIndex { !numberCharacters.contains($0) } ?? subpattern.endIndex
    let affixes = Affixes(
      prefix: affixParts(subpattern[..<start]), suffix: affixParts(subpattern[end...]))
    return (affixes, subpattern[start..<end])
  }

  /// The parts of an affix's text: `-`, `+`, and `%` are signs, text in
  /// single quotes is literal, and `''` is a quote.
  private static func affixParts(_ text: Substring) -> [AffixPart] {
    var parts: [AffixPart] = []
    var literal = ""
    var quoted = false
    var previousWasQuote = false
    for character in text {
      if character == "'" {
        if previousWasQuote { literal.append("'") }
        quoted.toggle()
        previousWasQuote.toggle()
        continue
      }
      previousWasQuote = false
      let sign: AffixPart? =
        switch character {
        case "-" where !quoted: .minusSign
        case "+" where !quoted: .plusSign
        case "%" where !quoted: .percentSign
        default: nil
        }
      guard let sign else {
        literal.append(character)
        continue
      }
      if !literal.isEmpty { parts.append(.literal(literal)) }
      literal = ""
      parts.append(sign)
    }
    if !literal.isEmpty { parts.append(.literal(literal)) }
    return parts
  }
}
