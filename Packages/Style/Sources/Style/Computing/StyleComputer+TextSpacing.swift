import StyleOutput

extension StyleComputer {
  /// `letter-spacing`, `word-spacing`, `text-indent`, and `tab-size`. The
  /// spacings compute
  /// to an absolute length: `normal` is 0 and a percentage is of the
  /// element's font size (CSS Text 4, sections 8.1 and 8.2). `tab-size`
  /// keeps a number as a number and computes a length (CSS Text 3,
  /// section 4.2).
  func computeTextSpacing(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch (property, value) {
    case (.letterSpacing, _):
      style.update(\.letterSpacing, to: spacing(value, in: style))
    case (.tabSize, .number(let spaces)):
      style.update(\.tabSize, to: .number(spaces))
    case (.tabSize, .length(let length)):
      style.update(\.tabSize, to: .length(pixels: lengths(of: style).pixels(length)))
    case (.textIndent, _):
      guard let (amount, keywords) = TextIndentProperty.parts(of: value) else { return }
      let indent = TextIndent(
        lengths(of: style).lengthPercentage(amount),
        isEachLine: keywords.contains("each-line"), isHanging: keywords.contains("hanging"))
      style.update(\.textIndent, to: indent)
    case (.wordSpacing, _):
      style.update(\.wordSpacing, to: spacing(value, in: style))
    default:
      break
    }
  }

  private func spacing(_ value: SpecifiedValue, in style: ComputedStyle) -> Double {
    guard case .length(let length) = value else { return 0 }
    let percent = length.percentage.map { style.fontSize * $0 / 100 } ?? 0
    return lengths(of: style).pixels(length) + percent
  }
}
