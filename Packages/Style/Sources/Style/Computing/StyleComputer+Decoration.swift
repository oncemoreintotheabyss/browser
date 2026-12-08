import StyleOutput

extension StyleComputer {
  /// `text-decoration-line`, `-style`, `-thickness`, and
  /// `text-underline-offset`. A percentage of the last two "refers to 1em"
  /// and computes to an absolute length (CSS Text Decoration 4, sections
  /// 4.1 and 4.2).
  func computeDecoration(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch (property, value) {
    case (.textDecorationLine, .textDecorationLine(let line)):
      style.update(\.textDecorationLine, to: line)
    case (.textDecorationLine, .keyword("none")):
      style.update(\.textDecorationLine, to: .none)
    case (.textDecorationStyle, .keyword(let keyword)):
      if let decorationStyle = TextDecorationStyle(rawValue: keyword) {
        style.update(\.textDecorationStyle, to: decorationStyle)
      }
    case (.textDecorationThickness, .keyword("from-font")):
      style.update(\.textDecorationThickness, to: .fromFont)
    case (.textDecorationThickness, .keyword("auto")):
      style.update(\.textDecorationThickness, to: .auto)
    case (.textDecorationThickness, .length(let length)):
      style.update(\.textDecorationThickness, to: .length(emRelativePixels(length, in: style)))
    case (.textUnderlineOffset, .keyword("auto")):
      style.update(\.textUnderlineOffset, to: .auto)
    case (.textUnderlineOffset, .length(let length)):
      style.update(\.textUnderlineOffset, to: .length(emRelativePixels(length, in: style)))
    default:
      break
    }
  }

  /// A length whose percentage is of the element's font size.
  private func emRelativePixels(_ length: SpecifiedLength, in style: ComputedStyle) -> Double {
    let percent = length.percentage.map { style.fontSize * $0 / 100 } ?? 0
    return lengths(of: style).pixels(length) + percent
  }
}
