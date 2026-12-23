import StyleOutput

extension StyleComputer {
  /// `column-span`, `hyphenate-limit-lines`, and `max-lines`: a keyword or
  /// an integer, as specified; `hyphenate-limit-chars`, three of them.
  func computeLineCount(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch (property, value) {
    case (.columnSpan, .keyword("all")):
      style.update(\.columnSpan, to: .all)
    case (.columnSpan, .keyword):
      style.update(\.columnSpan, to: .none)
    case (.columnSpan, .integer(let integer)):
      style.update(\.columnSpan, to: .integer(integer))
    case (.hyphenateLimitChars, .hyphenationCharacterLimits(let limits)):
      style.update(\.hyphenateLimitChars, to: limits)
    case (.hyphenateLimitLines, .keyword):
      style.update(\.hyphenateLimitLines, to: .noLimit)
    case (.hyphenateLimitLines, .integer(let integer)):
      style.update(\.hyphenateLimitLines, to: .integer(integer))
    case (.maxLines, .keyword):
      style.update(\.maxLines, to: .none)
    case (.maxLines, .integer(let integer)):
      style.update(\.maxLines, to: .integer(integer))
    default:
      break
    }
  }
}
