/// The order of the cascade layers of one origin: CSS Cascading and
/// Inheritance 5, section 6.4.3.
///
/// "Cascade layers are sorted by the order in which they first are
/// declared, with nested layers grouped within their parent layer.
/// Unlayered rules are sorted later than any layered rules within the same
/// parent layer." So the layers form a tree in order of first declaration,
/// and the order is a post-order walk of it: a layer's nested layers, then
/// the layer's own rules (its "implicit sub-layer"); the root's own rules are
/// the unlayered ones and come last.
struct LayerOrder {
  /// One segment of a layer name, with anonymous segments made unique
  /// across stylesheets.
  enum Key: Hashable {
    case anonymous(stylesheet: Int, number: Int)
    case named(String)
  }

  private final class Node {
    var children: [Key: Node] = [:]
    var order: [Key] = []
  }

  private let root = Node()

  /// Adds a layer, and its ancestors, if they are not known yet.
  func register(_ path: [Key]) {
    var node = root
    for key in path {
      if let child = node.children[key] {
        node = child
      } else {
        let child = Node()
        node.children[key] = child
        node.order.append(key)
        node = child
      }
    }
  }

  /// Each layer's position, from 0 for the first; unlayered rules are at
  /// ``count``.
  func ranks() -> (ranks: [[Key]: Int], count: Int) {
    var ranks: [[Key]: Int] = [:]
    var next = 0
    func visit(_ node: Node, path: [Key]) {
      for key in node.order {
        guard let child = node.children[key] else { continue }
        visit(child, path: path + [key])
      }
      if !path.isEmpty {
        ranks[path] = next
        next += 1
      }
    }
    visit(root, path: [])
    return (ranks, next)
  }
}
