import StyleOutput

extension TextIndent {
  /// How far a line starts from the start edge of its block container, whose
  /// content box is `width` wide.
  ///
  /// [CSS Text 3, section 8.1](https://drafts.csswg.org/css-text-3/#text-indent-property):
  /// "The indent is treated as a margin applied to the start edge of the line
  /// box. Unless otherwise specified by the each-line and/or hanging
  /// keywords, only lines that are the first formatted line of an element are
  /// affected."
  func indentation(isFirstLine: Bool, followsForcedBreak: Bool, in width: Double) -> Double {
    let startsParagraph = isFirstLine || isEachLine && followsForcedBreak
    return startsParagraph != isHanging ? amount.resolved(against: width) : 0
  }
}
