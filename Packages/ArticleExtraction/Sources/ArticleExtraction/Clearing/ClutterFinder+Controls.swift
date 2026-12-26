import DOM

extension ClutterFinder {
  /// Whether `element` is only something to press, such as the controls of a video player
  /// that a script draws: several buttons, and nothing to read or look at besides them.
  /// With a slider among them, short lines and lists are the player's menus.
  func isControls(_ element: NodeID) -> Bool {
    guard text[element].running == 0 else { return false }
    var buttons = 0
    var hasSlider = false
    var hasLines = false
    var next = dom.following(element, within: element)
    while let node = next {
      let isButton =
        dom.isElement(node, namedOneOf: ["button"]) || dom.hasRole(in: ["button"], node)
      if isButton {
        buttons += 1
      } else if dom.isMedia(node) || dom.isElement(node, namedOneOf: ["pre", "table"])
        || dom.headingLevel(of: node) != nil
      {
        return false
      }
      hasSlider = hasSlider || dom.hasRole(in: ["slider"], node)
      hasLines = hasLines || (!isButton && dom.isTextElement(node))
      next =
        isButton
        ? dom.followingSkippingDescendants(node, within: element)
        : dom.following(node, within: element)
    }
    return buttons >= Self.fewestButtons && (hasSlider || !hasLines)
  }

  private static let fewestButtons = 3
}
