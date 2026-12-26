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
      let isHidden = tree.dom.kind(of: node) == .element && tree.dom.isHidden(node)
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
