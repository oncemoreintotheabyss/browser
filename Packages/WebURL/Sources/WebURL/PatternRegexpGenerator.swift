/// A part list's regular expression, in ECMAScript syntax, and the names of
/// its capturing groups in order.
struct PatternRegexp: Sendable, Hashable {
  var source: String
  var groupNames: [String]
}

/// Converts a part list to a regular expression.
/// https://urlpattern.spec.whatwg.org/#converting-part-lists-to-regular-expressions
struct PatternRegexpGenerator: Sendable {
  let options: PatternOptions
  private let escaper = PatternEscaper()

  /// https://urlpattern.spec.whatwg.org/#generate-a-regular-expression-and-name-list
  func generate(_ parts: [PatternPart]) -> PatternRegexp {
    var result = "^"
    var groupNames: [String] = []
    for part in parts {
      if part.kind == .fixedText {
        result += fixedText(part)
        continue
      }
      groupNames.append(part.name)
      result += group(part)
    }
    result += "$"
    return PatternRegexp(source: result, groupNames: groupNames)
  }

  private func fixedText(_ part: PatternPart) -> String {
    if part.modifier == .none {
      return escaper.regexp(part.value)
    }
    return "(?:" + escaper.regexp(part.value) + ")" + part.modifier.string
  }

  private func group(_ part: PatternPart) -> String {
    let regexpValue =
      switch part.kind {
      case .segmentWildcard: options.segmentWildcardRegexp
      case .fullWildcard: PatternOptions.fullWildcardRegexp
      default: part.value
      }
    let prefix = escaper.regexp(part.prefix)
    let suffix = escaper.regexp(part.suffix)
    let isRepeating = part.modifier == .zeroOrMore || part.modifier == .oneOrMore
    let modifier = part.modifier.string
    if part.prefix.isEmpty, part.suffix.isEmpty {
      if !isRepeating {
        return "(" + regexpValue + ")" + modifier
      }
      return "((?:" + regexpValue + ")" + modifier + ")"
    }
    if !isRepeating {
      return "(?:" + prefix + "(" + regexpValue + ")" + suffix + ")" + modifier
    }
    // The prefix and suffix go between repetitions, not before the first or
    // after the last.
    let repeated =
      "(?:" + prefix + "((?:" + regexpValue + ")(?:" + suffix + prefix + "(?:" + regexpValue
      + "))*)" + suffix + ")"
    return part.modifier == .zeroOrMore ? repeated + "?" : repeated
  }
}
