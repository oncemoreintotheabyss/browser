import DOM

extension Page {
  /// Takes out of the body what is not an article wherever it stands, so that the article is
  /// looked for, and shown, without it.
  mutating func removeClutter() {
    guard let body else { return }
    let clutter = ClutterFinder(body: body, in: tree.dom)
    var next = tree.dom.following(body, within: body)
    while let node = next {
      let isClutter = tree.dom.kind(of: node) == .element && clutter.contains(node)
      next =
        isClutter
        ? tree.dom.followingSkippingDescendants(node, within: body)
        : tree.dom.following(node, within: body)
      if isClutter { removeWithLoneHeading(node) }
    }
  }

  /// Removes `node`, and the heading right before it if that is left with nothing under it.
  private mutating func removeWithLoneHeading(_ node: NodeID) {
    let dom = tree.dom
    let before = dom.previousElementSibling(of: node)
    let after = dom.nextElementSibling(of: node)
    tree.dom.remove(node)
    guard let before, let level = dom.headingLevel(of: before) else { return }
    if let after {
      guard let nextLevel = dom.headingLevel(of: after), nextLevel <= level else { return }
    }
    tree.dom.remove(before)
  }
}
