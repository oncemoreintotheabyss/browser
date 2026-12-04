/// Which `white-space`, `word-break`, `overflow-wrap`, and `line-break`
/// apply where in a paragraph, once inline boxes may set their own.
///
/// Each box inherits what it does not set from the box around it, and the
/// outermost boxes from the paragraph. A character takes the style of the
/// innermost box it is in.
///
/// CSS Text 3 §5.5: "For soft wrap opportunities created by characters
/// that disappear at the line break (e.g. U+0020 SPACE), properties on the
/// box directly containing that character control the line breaking at
/// that opportunity. For soft wrap opportunities defined by the boundary
/// between two characters or atomic inlines, the white-space property on
/// the nearest common ancestor of the two characters controls breaking;
/// which elements' line-break, word-break, and overflow-wrap properties
/// control the determination of soft wrap opportunities at such
/// boundaries is undefined in this level." Here the nearest common
/// ancestor decides all four at a boundary.
struct BreakingStyles {
  private let text: ParagraphText
  private let tree: InlineBoxTree
  private let paragraphStyle: ParagraphStyle
  private let boxStyles: [ParagraphStyle]

  /// For each span, the style of the innermost box it is in.
  private let spanStyles: [ParagraphStyle]

  init(paragraphStyle: ParagraphStyle, tree: InlineBoxTree, text: ParagraphText) {
    var boxStyles = [ParagraphStyle](repeating: paragraphStyle, count: tree.boxes.count)
    for box in tree.innermostFirst.reversed() {
      let parent = Self.innermost(of: tree.ancestors[box], in: tree)
      let inherited = parent.map { boxStyles[$0] } ?? paragraphStyle
      boxStyles[box] = Self.style(of: tree.boxes[box], inheriting: inherited)
    }
    self.text = text
    self.tree = tree
    self.paragraphStyle = paragraphStyle
    self.boxStyles = boxStyles
    spanStyles = tree.spanBoxes.map { boxes in
      Self.innermost(of: boxes, in: tree).map { boxStyles[$0] } ?? paragraphStyle
    }
  }

  /// The style of the scalar at `index`.
  func style(ofScalar index: Int) -> ParagraphStyle {
    spanStyles[text.spanIndices[index]]
  }

  /// The style that decides whether a line may break before the scalar at
  /// `index`, from 1 to one less than the number of scalars: the style of
  /// the space or tab before it, or of the nearest box that holds both
  /// scalars.
  func style(before index: Int) -> ParagraphStyle {
    if text.scalars[index - 1].isSpaceOrTab {
      return style(ofScalar: index - 1)
    }
    let before = text.spanIndices[index - 1]
    let after = text.spanIndices[index]
    guard before != after else { return spanStyles[before] }

    let shared = tree.spanBoxes[before].intersection(tree.spanBoxes[after])
    return Self.innermost(of: shared, in: tree).map { boxStyles[$0] } ?? paragraphStyle
  }

  private static func innermost(of boxes: Set<Int>, in tree: InlineBoxTree) -> Int? {
    boxes.max { tree.depth(of: $0) < tree.depth(of: $1) }
  }

  private static func style(of box: InlineBox, inheriting parent: ParagraphStyle)
    -> ParagraphStyle
  {
    var style = parent
    style.whiteSpace = box.whiteSpace ?? style.whiteSpace
    style.wordBreak = box.wordBreak ?? style.wordBreak
    style.overflowWrap = box.overflowWrap ?? style.overflowWrap
    style.lineBreak = box.lineBreak ?? style.lineBreak
    return style
  }
}

extension Unicode.Scalar {
  /// U+0020 SPACE or U+0009 TAB: the white space that hangs at the end of
  /// a line, and after which `break-spaces` breaks.
  var isSpaceOrTab: Bool {
    self == " " || self == "\t"
  }
}
