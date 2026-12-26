import DOM

extension Page {
  /// Takes out of `article` the elements that only stand around others and say nothing: the
  /// ones a page needs to place its parts, and those that only gave a look.
  mutating func unwrapWrappers(in article: NodeID) {
    let targets = linkTargets(in: article)
    for element in elements(namedOneOf: Self.elementsForLooks, in: article)
    where tree.dom.isElement(element, namedOneOf: ["center", "font"])
      || tree.dom.attributes(of: element).isEmpty
    {
      unwrap(element)
    }
    // From the inside out, so that a wrapper of wrappers sees what is left.
    for element in elements(namedOneOf: ["div"], in: article).reversed()
    where isOnlyAround(element, in: article) && !isTarget(element, of: targets)
      && !tree.dom.hasRole(in: ["note"], element)
    {
      unwrap(element)
    }
  }

  /// Whether `element` holds at most one element and no text of its own, or is the only
  /// thing in the article.
  private func isOnlyAround(_ element: NodeID, in article: NodeID) -> Bool {
    let children = shownChildren(of: element)
    if children.count <= 1 { return children.allSatisfy { tree.dom.kind(of: $0) == .element } }
    return tree.dom.parent(of: element) == article && shownChildren(of: article).count == 1
  }

  private func shownChildren(of element: NodeID) -> [NodeID] {
    tree.dom.children(of: element).filter { child in
      !tree.dom.kind(of: child).isText || tree.dom.textContent(of: child)?.nonEmptyText != nil
    }
  }

  private static let elementsForLooks: Set<String> = ["center", "font", "span"]
}
