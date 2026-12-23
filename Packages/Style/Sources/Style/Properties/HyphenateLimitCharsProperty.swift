import StyleOutput

/// `hyphenate-limit-chars`: `[ auto | <integer> ]{1,3}`, [CSS Text 4,
/// section 6.3.4](https://drafts.csswg.org/css-text-4/#propdef-hyphenate-limit-chars):
/// "If the third value is missing, it is the same as the second. If the
/// second is missing, then it is auto." Nothing hyphenates yet; it is
/// computed for `getComputedStyle()`.
enum HyphenateLimitCharsProperty {
  static let definition = PropertyDefinition.longhand(.hyphenateLimitChars) { cursor in
    var limits: [Int?] = []
    while !cursor.isAtEnd {
      guard limits.count < 3 else { return nil }
      if cursor.consumeKeyword("auto") {
        limits.append(nil)
      } else if let integer = cursor.consumeInteger() {
        limits.append(integer)
      } else {
        return nil
      }
    }
    guard let word = limits.first else { return nil }
    let before = limits.count > 1 ? limits[1] : nil
    let after = limits.count > 2 ? limits[2] : before
    return .hyphenationCharacterLimits(
      HyphenationCharacterLimits(word: word, before: before, after: after))
  }
}
