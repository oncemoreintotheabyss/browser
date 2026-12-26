import DOM
import Infra

extension Page {
  /// Takes out of the body what the page hides: such parts are for later or for a script,
  /// and often repeat the article or sell something.
  ///
  /// The body itself stays, as some pages hide it until their script has run.
  mutating func removeHiddenElements() {
    guard let body else { return }
    var next = tree.dom.following(body, within: body)
    while let node = next {
      let isHidden =
        tree.dom.kind(of: node) == .element && tree.dom.isHidden(node)
        && !tree.dom.isOnlyFormula(node)
      next =
        isHidden
        ? tree.dom.followingSkippingDescendants(node, within: body)
        : tree.dom.following(node, within: body)
      if isHidden { tree.dom.remove(node) }
    }
  }
}

extension DOMTree {
  /// Whether the markup alone says `element` does not show. `hidden="until-found"` is text
  /// that a reader can find in the page, so it stays.
  ///
  /// https://html.spec.whatwg.org/multipage/interaction.html#the-hidden-attribute
  /// https://w3c.github.io/aria/#aria-hidden
  fileprivate func isHidden(_ element: NodeID) -> Bool {
    if let hidden = attribute("hidden", of: element),
      !hidden.isASCIICaseInsensitiveMatch("until-found")
    {
      return true
    }
    if attribute("aria-hidden", of: element) == "true" { return true }
    return attribute("style", of: element)?.isHidingStyle ?? false
  }

  /// Whether `element` holds a formula and nothing else. Pages hide it where they show a
  /// picture of it instead, but it is the formula itself.
  fileprivate func isOnlyFormula(_ element: NodeID) -> Bool {
    var node = element
    while !isElement(node, namedOneOf: ["math"]) {
      let shown = children(of: node).filter { textContent(of: $0)?.nonEmptyText != nil }
      guard shown.count == 1, kind(of: shown[0]) == .element else { return false }
      node = shown[0]
    }
    return true
  }
}

extension String {
  /// Whether this `style` attribute hides its element.
  fileprivate var isHidingStyle: Bool {
    split(separator: ";").contains { declaration in
      let parts = declaration.split(separator: ":", maxSplits: 1)
        .map { String($0).nonEmptyText?.asciiLowercased() ?? "" }
      guard parts.count == 2 else { return false }
      let value = parts[1].split(separator: "!").first?.trimmingSuffix { $0 == " " } ?? ""
      return (parts[0] == "display" && value == "none")
        || (parts[0] == "visibility" && value == "hidden")
    }
  }
}

extension Substring {
  fileprivate func trimmingSuffix(while matches: (Character) -> Bool) -> Substring {
    var rest = self
    while let last = rest.last, matches(last) { rest.removeLast() }
    return rest
  }
}
