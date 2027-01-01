import StyleOutput

extension AnonymousBoxes {
  /// A flex container's children as flex items: each in-flow child is an
  /// item, and each run of text and inline content between them is wrapped
  /// in an anonymous block item, unless it is only white space that
  /// collapses away. `float` does not apply to a flex item, so an item
  /// that floats is in flow. Absolutely positioned children stay as they
  /// are, and end the run before them: a run is "contiguous".
  ///
  /// [CSS Flexible Box Layout 1, section 4](https://drafts.csswg.org/css-flexbox-1/#flex-items)
  static func wrappingFlexItems(in container: Box) -> Box {
    var result = container
    result.children = []
    var run: [Box] = []
    func endRun() {
      defer { run = [] }
      guard !run.allSatisfy(\.isCollapsibleWhiteSpace) else { return }
      var item = Box(kind: .block, node: nil, style: ComputedStyle(inheritingFrom: container.style))
      item.style.display = .block
      item.children = run
      item.isFlexItem = true
      result.children.append(item)
    }
    for child in container.children {
      if child.isAbsolutelyPositioned {
        endRun()
        result.children.append(child)
      } else if case .text = child.kind {
        run.append(child)
      } else if child.kind == .inline {
        run.append(child)
      } else {
        endRun()
        var item = child
        item.kind = .block
        item.style.float = .none
        item.isFlexItem = true
        result.children.append(item)
      }
    }
    endRun()
    return result
  }
}
