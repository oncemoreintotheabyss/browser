import DOM
import Style
import StyleOutput

extension TestScriptEvaluator {
  /// `offsetWidth` as far as the computed style decides it, without
  /// layout: 0 for an element that makes no box (it or an ancestor is
  /// `display: none`, or it is `display: contents`), and otherwise its
  /// border box width when `width` is a length in pixels and its padding
  /// and borders are too. Anything else needs layout and is a failure.
  ///
  /// [CSSOM View, section 7](https://drafts.csswg.org/cssom-view/#dom-htmlelement-offsetwidth):
  /// "If the element does not have any associated box return zero";
  /// otherwise the border edge width of its first CSS layout box.
  func offsetWidth(of element: NodeID) throws -> Double {
    guard let node = styled.styledNode(for: element) else {
      throw Failure(description: "element has no style")
    }
    var ancestor: StyledNodeID? = node
    while let current = ancestor {
      let display = styled.tree.style(of: current).display
      if display == .none || (current == node && display == .contents) { return 0 }
      ancestor = styled.tree.parent(of: current)
    }
    let style = styled.tree.style(of: node)
    guard case .lengthPercentage(.length(let width)) = style.width,
      case .length(let paddingLeft) = style.paddingLeft,
      case .length(let paddingRight) = style.paddingRight
    else { throw Failure(description: "offsetWidth needs layout") }
    if style.boxSizing == .borderBox { return width }
    return width + paddingLeft + paddingRight + style.borderLeftWidth + style.borderRightWidth
  }
}
