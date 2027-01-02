import StyleOutput

/// The two fix-ups that make every block container hold either only
/// block-level boxes or only inline-level boxes.
enum AnonymousBoxes {
  /// Wraps each run of inline-level children in an anonymous block box, when
  /// the block container also has a block-level child.
  ///
  /// [CSS 2, section 9.2.1.1](https://drafts.csswg.org/css2/#anonymous-block-level):
  /// "if a block container box [...] has a block-level box inside it [...],
  /// then we force it to have only block-level boxes inside it."
  ///
  /// A run that is nothing but collapsible white space gets no box: its
  /// text would be collapsed away, and section 9.2.2.1 says such content
  /// generates no boxes. This is what keeps the line breaks between two
  /// paragraphs in the source from becoming empty boxes between them.
  static func wrappingInlineRuns(in container: Box) -> Box {
    guard container.children.contains(where: \.isInFlowBlockLevel) else { return container }
    var result = container
    result.children = []
    var run: [Box] = []
    for child in container.children {
      if child.isInFlowBlockLevel {
        result.children.append(contentsOf: anonymousBlock(holding: run, in: result))
        result.children.append(child)
        run = []
      } else {
        run.append(child)
      }
    }
    result.children.append(contentsOf: anonymousBlock(holding: run, in: result))
    return result
  }

  /// The anonymous block box for one run of inline-level boxes, or nothing
  /// when the run is empty or would collapse away.
  ///
  /// Floats are not inline-level, but they stay in the run they are in, so
  /// that a float among text is placed with the line it is on. A run of
  /// nothing but floats and white space gets no box: the floats become
  /// children of the container among its blocks.
  ///
  /// `container` has the children before the run.
  private static func anonymousBlock(holding run: [Box], in container: Box) -> [Box] {
    guard !run.allSatisfy(\.isCollapsibleWhiteSpaceOrOutOfFlow) else {
      return run.filter(\.isOutOfFlow)
    }
    // "The properties of anonymous boxes are inherited from the enclosing
    // non-anonymous box [...]. Non-inherited properties have their initial
    // value."
    var style = ComputedStyle(inheritingFrom: container.style)
    style.display = .block
    // "The first line of an anonymous block box is only affected if it is the
    // first child of its parent element." (CSS Text 3, section 8.1)
    if container.children.contains(where: \.isInFlowBlockLevel) { style.textIndent = .zero }
    let overflow = LineOverflow(of: container)
    var box = Box(kind: .block, node: nil, style: style, children: run, lineOverflow: overflow)
    box.enclosingNode = container.node ?? container.enclosingNode
    return [box]
  }

  /// Breaks an inline box around the block-level boxes inside it.
  ///
  /// [CSS 2, section 9.2.1.1](https://drafts.csswg.org/css2/#anonymous-block-level):
  /// "When an inline box contains an in-flow block-level box, the inline box
  /// (and its inline ancestors within the same line box) is broken around
  /// the block-level box (and any block-level siblings that are consecutive
  /// or separated only by collapsible whitespace and/or out-of-flow
  /// elements), splitting the inline box into two boxes (even if either
  /// side is empty), one on each side of the block-level box(es)."
  ///
  /// The result is the pieces in order: inline, block, inline, and so on.
  /// They become children of the inline box's parent. If that parent is an
  /// inline box it is split in turn; if it is a block container, the inline
  /// pieces are wrapped in anonymous block boxes.
  static func splittingAroundBlocks(_ inline: Box) -> [Box] {
    guard inline.children.contains(where: \.isInFlowBlockLevel) else { return [inline] }
    var pieces: [Box] = []
    var run: [Box] = []
    for child in inline.children {
      if child.isInFlowBlockLevel {
        // Blocks with only collapsible white space and out-of-flow boxes
        // between them are one break, not two: nothing is put between them
        // but the out-of-flow boxes.
        if pieces.isEmpty || !run.allSatisfy(\.isCollapsibleWhiteSpaceOrOutOfFlow) {
          pieces.append(piece(of: inline, holding: run, isFirst: pieces.isEmpty, isLast: false))
        } else {
          pieces.append(contentsOf: run.filter(\.isOutOfFlow))
        }
        pieces.append(child)
        run = []
      } else {
        run.append(child)
      }
    }
    pieces.append(piece(of: inline, holding: run, isFirst: false, isLast: true))
    return pieces
  }

  /// One piece of a split inline box. A piece keeps an edge only if the box
  /// it was split from had it, so splitting a piece again splits correctly.
  private static func piece(of inline: Box, holding run: [Box], isFirst: Bool, isLast: Bool) -> Box
  {
    var piece = inline
    piece.children = run
    piece.hasStartEdge = inline.hasStartEdge && isFirst
    piece.hasEndEdge = inline.hasEndEdge && isLast
    return piece
  }
}
