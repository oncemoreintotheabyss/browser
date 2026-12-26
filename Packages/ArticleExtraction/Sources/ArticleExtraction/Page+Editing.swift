import DOM
import Infra

/// Changing the page's tree. Each only moves nodes to where nodes like them already were, so
/// the DOM never refuses.
extension Page {
  /// A new `name` element that is in no tree yet.
  mutating func makeElement(_ name: String) -> NodeID {
    tree.dom.createElement(
      localName: name, namespace: .htmlNamespace, in: tree.dom.nodeDocument(of: document))
  }

  mutating func append(_ node: NodeID, to parent: NodeID) {
    _ = try? tree.dom.append(node, to: parent)
  }

  mutating func insert(_ node: NodeID, before sibling: NodeID) {
    guard let parent = tree.dom.parent(of: sibling) else { return }
    _ = try? tree.dom.insert(node, into: parent, before: sibling)
  }

  /// Puts what is in `element` in its place.
  mutating func unwrap(_ element: NodeID) {
    for child in tree.dom.children(of: element) { insert(child, before: element) }
    tree.dom.remove(element)
  }

  /// Puts a new `name` element with the same content and the same attributes in the place of
  /// `element`.
  mutating func rename(_ element: NodeID, to name: String) {
    let renamed = makeElement(name)
    for attribute in tree.dom.attributes(of: element) {
      tree.dom.setAttribute(attribute, on: renamed)
    }
    for child in tree.dom.children(of: element) { append(child, to: renamed) }
    insert(renamed, before: element)
    tree.dom.remove(element)
  }

  /// Moves `parts` into one new element, which holds the article from here on.
  mutating func gather(_ parts: [NodeID]) -> NodeID {
    let article = makeElement("div")
    for part in parts {
      let nodes = part == body ? tree.dom.children(of: part) : [part]
      for node in nodes { append(node, to: article) }
    }
    return article
  }

  /// The elements in `root` with one of `names`, in tree order, drawings and formulas too.
  func elements(namedOneOf names: Set<String>, inAnyNamespaceOf root: NodeID) -> [NodeID] {
    tree.dom.descendants(of: root).filter { tree.dom.isElement($0, namedOneOf: names) }
  }

  /// The elements in `root` with one of `names`, in tree order, leaving out drawings and
  /// formulas.
  func elements(namedOneOf names: Set<String>, in root: NodeID) -> [NodeID] {
    tree.dom.descendants(of: root).filter { node in
      tree.dom.isElement(node, namedOneOf: names)
        && tree.dom.namespaceURI(of: node) == .htmlNamespace
    }
  }
}
