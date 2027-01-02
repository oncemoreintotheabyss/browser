import StyleOutput

extension StyleComputer {
  /// `column-span`, `hyphenate-limit-lines`, `max-lines`, and
  /// `-webkit-line-clamp`: a keyword or an integer, as specified; `hyphenate-limit-chars`, three of them;
  /// `text-combine-upright`, a keyword or the integer of `digits`;
  /// `initial-letter`, as specified.
  func computeLineCount(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch (property, value) {
    case (.textCombineUpright, .keyword("all")):
      style.update(\.textCombineUpright, to: .all)
    case (.textCombineUpright, .keyword):
      style.update(\.textCombineUpright, to: .none)
    case (.textCombineUpright, .integer(let integer)):
      style.update(\.textCombineUpright, to: .digits(integer))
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
    case (.initialLetter, .initialLetter(let letter)):
      style.update(\.initialLetter, to: letter)
    case (.maxLines, .keyword):
      style.update(\.maxLines, to: .none)
    case (.maxLines, .integer(let integer)):
      style.update(\.maxLines, to: .integer(integer))
    case (.webkitLineClamp, .keyword):
      style.update(\.webkitLineClamp, to: .none)
    case (.webkitLineClamp, .integer(let integer)):
      style.update(\.webkitLineClamp, to: .integer(integer))
    default:
      break
    }
  }
}
