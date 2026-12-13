import StyleOutput

/// A fieldset's rendered legend.
///
/// [HTML, section 15.3.13](https://html.spec.whatwg.org/multipage/rendering.html#rendered-legend):
/// "If the fieldset element has a child that matches the conditions in the
/// list below, then the first such child is the fieldset element's rendered
/// legend: The child is a legend element. The child's used value of 'float'
/// is 'none'. The child's used value of 'position' is not 'absolute' or
/// 'fixed'." And: "The element's box is expected to be [...] block-level";
/// "The 'display' value is expected to be blockified."
extension BoxTreeBuilder {
  /// The boxes of a fieldset's children, with the rendered legend's box, if
  /// there is one, taken out of them and blockified.
  func fieldsetBoxes(for children: [StyledNodeID]) -> (legends: [Box], children: [Box]) {
    var legends: [Box] = []
    var boxes: [Box] = []
    for child in children {
      if legends.isEmpty, let legend = renderedLegend(child) {
        legends = [legend]
      } else {
        boxes += self.boxes(for: child)
      }
    }
    return (legends, boxes)
  }

  /// The box of `node` as a rendered legend, or nil when it is not one or
  /// generates no box.
  private func renderedLegend(_ node: StyledNodeID) -> Box? {
    guard tree.elementName(of: node) == "legend" else { return nil }
    var style = tree.style(of: node)
    guard style.float == .none, style.position != .absolute, style.position != .fixed
    else { return nil }
    switch style.display {
    case .none, .contents:
      return nil
    case .box(.inline, let inside, let isListItem):
      style.display = .box(outside: .block, inside: inside, isListItem: isListItem)
    case .layoutInternal:
      style.display = .box(outside: .block, inside: .flow, isListItem: false)
    case .box:
      break
    }
    guard var box = boxes(for: node, style: style).first else { return nil }
    box.isRenderedLegend = true
    return box
  }
}
