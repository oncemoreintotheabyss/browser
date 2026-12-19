import Infra

/// Converts a part list back to a normalized pattern string.
/// https://urlpattern.spec.whatwg.org/#converting-part-lists-to-pattern-strings
struct PatternStringGenerator: Sendable {
  let options: PatternOptions
  private let escaper = PatternEscaper()

  /// https://urlpattern.spec.whatwg.org/#generate-a-pattern-string
  func generate(_ parts: [PatternPart]) -> String {
    var result = ""
    for (index, part) in parts.enumerated() {
      let previousPart = index > 0 ? parts[index - 1] : nil
      let nextPart = index < parts.count - 1 ? parts[index + 1] : nil
      if part.kind == .fixedText {
        result += fixedText(part)
        continue
      }
      result += group(part, previousPart: previousPart, nextPart: nextPart)
    }
    return result
  }

  private func fixedText(_ part: PatternPart) -> String {
    let value = escaper.patternString(part.value)
    if part.modifier == .none {
      return value
    }
    return "{" + value + "}" + part.modifier.string
  }

  private func group(
    _ part: PatternPart, previousPart: PatternPart?, nextPart: PatternPart?
  ) -> String {
    let hasCustomName = part.name.unicodeScalars.first?.isASCIIDigit == false
    let needsGrouping = needsGrouping(part, previousPart: previousPart, nextPart: nextPart)
    var result = needsGrouping ? "{" : ""
    result += escaper.patternString(part.prefix)
    if hasCustomName {
      result += ":" + part.name
    }
    result += matcher(
      part, hasCustomName: hasCustomName, previousPart: previousPart, needsGrouping: needsGrouping)
    if part.kind == .segmentWildcard, hasCustomName,
      part.suffix.unicodeScalars.first?.isValidNameCodePoint(first: false) == true
    {
      result += "\\"
    }
    result += escaper.patternString(part.suffix)
    if needsGrouping {
      result += "}"
    }
    return result + part.modifier.string
  }

  /// What follows a group's name: its regular expression, or `*`.
  private func matcher(
    _ part: PatternPart, hasCustomName: Bool, previousPart: PatternPart?, needsGrouping: Bool
  ) -> String {
    switch part.kind {
    case .regexp:
      return "(" + part.value + ")"
    case .segmentWildcard:
      return hasCustomName ? "" : "(" + options.segmentWildcardRegexp + ")"
    case .fullWildcard:
      let canBeAsterisk =
        previousPart == nil || previousPart?.kind == .fixedText
        || previousPart?.modifier != PatternPart.Modifier.none || needsGrouping
        || !part.prefix.isEmpty
      if !hasCustomName, canBeAsterisk {
        return "*"
      }
      return "(" + PatternOptions.fullWildcardRegexp + ")"
    case .fixedText:
      return ""
    }
  }

  /// Whether the group has to be written in braces to read back the same.
  private func needsGrouping(
    _ part: PatternPart, previousPart: PatternPart?, nextPart: PatternPart?
  ) -> Bool {
    if !part.suffix.isEmpty || (!part.prefix.isEmpty && part.prefix != options.prefixCodePoint) {
      return true
    }
    let hasCustomName = part.name.unicodeScalars.first?.isASCIIDigit == false
    if hasCustomName, part.kind == .segmentWildcard, part.modifier == .none, let nextPart,
      nextPart.prefix.isEmpty, nextPart.suffix.isEmpty
    {
      // The next part would otherwise read as more of this group's name.
      if nextPart.kind == .fixedText {
        if nextPart.value.unicodeScalars.first?.isValidNameCodePoint(first: false) == true {
          return true
        }
      } else if nextPart.name.unicodeScalars.first?.isASCIIDigit == true {
        return true
      }
    }
    // A prefix code point just before reads as this group's prefix.
    guard part.prefix.isEmpty, let previousPart, previousPart.kind == .fixedText else {
      return false
    }
    return previousPart.value.unicodeScalars.last.map { String($0) } == options.prefixCodePoint
  }
}
